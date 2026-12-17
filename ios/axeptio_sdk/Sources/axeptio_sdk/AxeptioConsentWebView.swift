import Flutter
import UIKit
import WebKit

private class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?
    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(controller, didReceive: message)
    }
}

class AxeptioConsentWebView: NSObject, FlutterPlatformView, WKScriptMessageHandler, WKNavigationDelegate {
    private let webView: WKWebView
    private let channel: FlutterMethodChannel
    private static let handlerName = "axeptioSdk"
    private var textSizeUserScript: WKUserScript
    private var textSizeObserver: NSObjectProtocol?

    init(
        frame: CGRect,
        viewId: Int64,
        args: [String: Any],
        messenger: FlutterBinaryMessenger,
        contentSizeCategory: UIContentSizeCategory = UIApplication.shared.preferredContentSizeCategory
    ) {
        let contentController = WKUserContentController()

        // 1. localStorage injection at document start
        var localStorageItems: [String: Any] = [
            "_ax_app_sdk_mode": true,
            "_ax_user_cookies_duration": args["cookiesDurationDays"] as? Int ?? 190,
        ]
        if let attDenied = args["attDenied"] as? Bool, attDenied {
            localStorageItems["_ax_app_att_denied"] = true
        }
        if let tcString = args["storedTcString"] as? String {
            localStorageItems["_ax_tcstring"] = tcString
        }
        for (key, value) in localStorageItems {
            let stringValue = "\(value)"
            let escaped = stringValue.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "'", with: "\\'")
            contentController.addUserScript(WKUserScript(
                source: "window.localStorage.setItem('\(key)', '\(escaped)');",
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            ))
        }

        // 2. axeptioAppSdk polyfill — inject at document start so it's available
        // before the page's deferred scripts initialize
        let polyfill = """
        window.axeptioAppSdk = window.axeptioAppSdk || {};
        if (typeof window.axeptioAppSdk.onEvent !== 'function') {
            window.axeptioAppSdk.onEvent = function (name, payload) {
                var handler = window.webkit.messageHandlers.axeptioSdk;
                if (handler) {
                    handler.postMessage({name: name, payload: payload});
                }
            };
        }
        """
        contentController.addUserScript(WKUserScript(
            source: polyfill,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))

        // 3. Dynamic Type: a WKWebView keeps the page's text size whatever the system setting
        textSizeUserScript = Self.textSizeUserScript(for: contentSizeCategory)
        contentController.addUserScript(textSizeUserScript)

        // 4. Configure WKWebView
        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = .nonPersistent()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // iPad defaults to desktop content mode, where WebKit ignores -webkit-text-size-adjust
        config.defaultWebpagePreferences.preferredContentMode = .mobile
        webView = WKWebView(frame: frame, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear

        channel = FlutterMethodChannel(
            name: "axeptio/consent_webview_\(viewId)",
            binaryMessenger: messenger
        )

        super.init()

        contentController.add(WeakScriptMessageHandler(delegate: self), name: Self.handlerName)
        webView.navigationDelegate = self
        textSizeObserver = NotificationCenter.default.addObserver(
            forName: UIContentSizeCategory.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let category = notification.userInfo?[UIContentSizeCategory.newValueUserInfoKey]
                as? UIContentSizeCategory ?? UIApplication.shared.preferredContentSizeCategory
            self?.applyTextSize(for: category)
        }

        // 5. Handle method calls from Dart (e.g. runJavaScript)
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(FlutterError(code: "DISPOSED", message: "WebView disposed", details: nil))
                return
            }
            switch call.method {
            case "runJavaScript":
                if let js = call.arguments as? String {
                    self.webView.evaluateJavaScript(js) { _, error in
                        if let error = error {
                            result(FlutterError(code: "JS_ERROR", message: error.localizedDescription, details: nil))
                        } else {
                            result(nil)
                        }
                    }
                } else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Expected String", details: nil))
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        // 6. Seed the stored widget cookies, then load the consent URL
        if let urlString = args["url"] as? String, let url = URL(string: urlString) {
            let storedCookies = args["storedCookies"] as? [String: String] ?? [:]
            seedCookies(storedCookies, host: url.host ?? "") { [weak self] in
                self?.webView.load(URLRequest(url: url))
            }
        } else {
            channel.invokeMethod("onError", arguments: [
                "type": "argument",
                "message": "Missing or invalid URL argument",
            ])
        }
    }

    func view() -> UIView { webView }

    // incident: SUP-1391, the banner ignored Dynamic Type; scale with native body text, not UIFontMetrics (caps at 282%)
    static func textSizePercent(for category: UIContentSizeCategory) -> Int {
        let resolved: UIContentSizeCategory = category == .unspecified ? .large : category
        func bodyPointSize(_ category: UIContentSizeCategory) -> CGFloat {
            UIFont.preferredFont(
                forTextStyle: .body,
                compatibleWith: UITraitCollection(preferredContentSizeCategory: category)
            ).pointSize
        }
        return Int((bodyPointSize(resolved) / bodyPointSize(.large) * 100).rounded())
    }

    private static func textSizeUserScript(for category: UIContentSizeCategory) -> WKUserScript {
        WKUserScript(
            source: textSizeScript(percent: textSizePercent(for: category)),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
    }

    // Rescale the open page now, and swap the document-start script so later navigations keep the size
    private func applyTextSize(for category: UIContentSizeCategory) {
        let controller = webView.configuration.userContentController
        let others = controller.userScripts.filter { $0 !== textSizeUserScript }
        textSizeUserScript = Self.textSizeUserScript(for: category)
        controller.removeAllUserScripts()
        (others + [textSizeUserScript]).forEach(controller.addUserScript)
        webView.evaluateJavaScript(textSizeUserScript.source)
    }

    // Inherited from the root, so it reaches the widget's shadow DOM; !important beats page CSS on <html>
    static func textSizeScript(percent: Int) -> String {
        "document.documentElement.style.setProperty('-webkit-text-size-adjust', '\(percent)%', 'important');"
    }

    // incident: SUP-1282, an empty nonPersistent jar made the widget refetch the token consent and close
    private func seedCookies(_ cookies: [String: String], host: String, completion: @escaping () -> Void) {
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let group = DispatchGroup()
        for (name, value) in cookies {
            guard let cookie = HTTPCookie(properties: [
                .domain: host,
                .path: "/",
                .name: name,
                .value: value,
                .secure: "TRUE",
            ]) else { continue }
            group.enter()
            cookieStore.setCookie(cookie) { group.leave() }
        }
        group.notify(queue: .main, execute: completion)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? [String: Any],
              let event = body["name"] as? String else { return }
        var arguments: [String: Any] = ["name": event]
        if let payload = body["payload"] {
            arguments["payload"] = payload
        }
        channel.invokeMethod("onJsEvent", arguments: arguments)
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if let url = navigationAction.request.url,
           url.scheme == "https",
           url.host == "static.axept.io" {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if let httpResponse = navigationResponse.response as? HTTPURLResponse,
           navigationResponse.isForMainFrame,
           httpResponse.statusCode >= 400 {
            channel.invokeMethod("onError", arguments: [
                "type": "http",
                "message": "HTTP error \(httpResponse.statusCode)",
            ])
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        channel.invokeMethod("onError", arguments: [
            "type": "navigation",
            "message": error.localizedDescription,
        ])
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        channel.invokeMethod("onError", arguments: [
            "type": "navigation",
            "message": error.localizedDescription,
        ])
    }

    deinit {
        if let textSizeObserver = textSizeObserver {
            NotificationCenter.default.removeObserver(textSizeObserver)
        }
        webView.configuration.userContentController.removeScriptMessageHandler(forName: Self.handlerName)
        channel.setMethodCallHandler(nil)
    }
}
