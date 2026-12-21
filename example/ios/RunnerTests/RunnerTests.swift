import Flutter
import UIKit
import WebKit
import XCTest

@testable import axeptio_sdk

// This demonstrates a simple unit test of the Swift portion of this plugin's implementation.
//
// See https://developer.apple.com/documentation/xctest for more information about using XCTest.

class RunnerTests: XCTestCase {

  func testGetPlatformVersion() {
    let plugin = AxeptioSdkPlugin()

    let call = FlutterMethodCall(methodName: "getPlatformVersion", arguments: [])

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertEqual(result as! String, "iOS " + UIDevice.current.systemVersion)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }

}

/// Records nothing and answers nothing: enough for the consent view's method channel.
private class StubBinaryMessenger: NSObject, FlutterBinaryMessenger {
  func send(onChannel channel: String, message: Data?) {}
  func send(onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply? = nil) {}
  func setMessageHandlerOnChannel(
    _ channel: String, binaryMessageHandler handler: FlutterBinaryMessageHandler? = nil
  ) -> FlutterBinaryMessengerConnection { 0 }
  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}

// incident: SUP-1391, the consent WKWebView ignored the iOS Dynamic Type text size
class DynamicTypeTextSizeTests: XCTestCase {

  private static let allCategories: [UIContentSizeCategory] = [
    .extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge,
    .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge,
    .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge,
  ]

  private func makeConsentView(category: UIContentSizeCategory) -> AxeptioConsentWebView {
    AxeptioConsentWebView(
      frame: CGRect(x: 0, y: 0, width: 390, height: 844),
      viewId: 1,
      args: [:],
      messenger: StubBinaryMessenger(),
      contentSizeCategory: category
    )
  }

  func testPercentIsHundredAtDefaultSize() {
    XCTAssertEqual(AxeptioConsentWebView.textSizePercent(for: .large), 100)
    XCTAssertEqual(AxeptioConsentWebView.textSizePercent(for: .unspecified), 100)
  }

  func testPercentFollowsBodyTextForEveryCategory() {
    let defaultBody = UIFont.preferredFont(
      forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
    ).pointSize
    for category in Self.allCategories {
      let body = UIFont.preferredFont(
        forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: category)
      ).pointSize
      let expected = Int((body / defaultBody * 100).rounded())
      XCTAssertEqual(
        AxeptioConsentWebView.textSizePercent(for: category), expected, "category \(category.rawValue)")
    }
  }

  func testPercentGrowsWithEveryLargerCategory() {
    let percents = Self.allCategories.map(AxeptioConsentWebView.textSizePercent(for:))
    XCTAssertEqual(percents, percents.sorted())
    XCTAssertEqual(Set(percents).count, percents.count)
    XCTAssertGreaterThanOrEqual(percents.last!, 300)
  }

  func testScriptSetsTextSizeAdjustOnRootElement() {
    let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    let loaded = expectation(description: "page loaded")
    let delegate = LoadDelegate { loaded.fulfill() }
    webView.navigationDelegate = delegate
    webView.loadHTMLString("<html><body><p>Cookies</p></body></html>", baseURL: nil)
    wait(for: [loaded], timeout: 10)

    let evaluated = expectation(description: "script evaluated")
    let js = AxeptioConsentWebView.textSizeScript(percent: 312)
      + "; getComputedStyle(document.body).webkitTextSizeAdjust"
    webView.evaluateJavaScript(js) { value, error in
      XCTAssertNil(error)
      XCTAssertEqual(value as? String, "312%")
      evaluated.fulfill()
    }
    wait(for: [evaluated], timeout: 10)
  }

  func testWebViewInjectsTextSizeAtDocumentStart() {
    let view = makeConsentView(category: .accessibilityExtraExtraExtraLarge)
    let percent = AxeptioConsentWebView.textSizePercent(for: .accessibilityExtraExtraExtraLarge)
    let webView = view.view() as! WKWebView
    let scripts = webView.configuration.userContentController.userScripts.filter {
      $0.source == AxeptioConsentWebView.textSizeScript(percent: percent)
    }
    XCTAssertEqual(scripts.count, 1)
    XCTAssertEqual(scripts.first?.injectionTime, .atDocumentStart)
    XCTAssertEqual(scripts.first?.isForMainFrameOnly, true)
  }

  private func computedTextSizeAdjust(_ webView: WKWebView) -> String? {
    var value: String?
    let done = expectation(description: "computed style read")
    webView.evaluateJavaScript("getComputedStyle(document.body).webkitTextSizeAdjust") { result, _ in
      value = result as? String
      done.fulfill()
    }
    wait(for: [done], timeout: 10)
    return value
  }

  private func loadPage(in webView: WKWebView) {
    // WebKit throttles a web view that is in no window, so its first load can stall on a CI simulator
    let window = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
    XCTAssertNotNil(window, "the test host app has no key window to attach the web view to")
    window?.addSubview(webView)
    addTeardownBlock { webView.removeFromSuperview() }
    webView.loadHTMLString(
      "<html><body><p style=\"font-size:16px\">Cookies</p></body></html>",
      baseURL: URL(string: "https://static.axept.io/"))
    let loaded = expectation(description: "page loaded")
    func poll() {
      // readyState alone is already "complete" on the blank document before the HTML commits
      let js = "document.readyState === 'complete' && document.body.textContent === 'Cookies'"
      webView.evaluateJavaScript(js) { ready, _ in
        if ready as? Bool == true { loaded.fulfill() } else {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: poll)
        }
      }
    }
    poll()
    wait(for: [loaded], timeout: 30)
  }

  private func postTextSizeChange(to category: UIContentSizeCategory) {
    NotificationCenter.default.post(
      name: UIContentSizeCategory.didChangeNotification, object: nil,
      userInfo: [UIContentSizeCategory.newValueUserInfoKey: category])
  }

  func testOpenBannerRescalesWhenTextSizeChanges() {
    let view = makeConsentView(category: .large)
    let webView = view.view() as! WKWebView
    loadPage(in: webView)
    XCTAssertEqual(computedTextSizeAdjust(webView), "100%")

    postTextSizeChange(to: .accessibilityExtraExtraExtraLarge)
    let expected = "\(AxeptioConsentWebView.textSizePercent(for: .accessibilityExtraExtraExtraLarge))%"
    let rescaled = expectation(description: "rescaled")
    func poll(_ attempts: Int) {
      webView.evaluateJavaScript("getComputedStyle(document.body).webkitTextSizeAdjust") { value, _ in
        if value as? String == expected || attempts == 0 { rescaled.fulfill() } else {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { poll(attempts - 1) }
        }
      }
    }
    poll(50)
    wait(for: [rescaled], timeout: 10)
    XCTAssertEqual(computedTextSizeAdjust(webView), expected)
  }

  func testTextSizeChangeReplacesDocumentStartScript() {
    let view = makeConsentView(category: .large)
    let controller = (view.view() as! WKWebView).configuration.userContentController
    let scriptCount = controller.userScripts.count

    postTextSizeChange(to: .extraSmall)

    let newScript = AxeptioConsentWebView.textSizeScript(
      percent: AxeptioConsentWebView.textSizePercent(for: .extraSmall))
    let oldScript = AxeptioConsentWebView.textSizeScript(percent: 100)
    XCTAssertEqual(controller.userScripts.count, scriptCount)
    XCTAssertEqual(controller.userScripts.filter { $0.source == newScript }.count, 1)
    XCTAssertTrue(controller.userScripts.filter { $0.source == oldScript }.isEmpty)
    XCTAssertTrue(controller.userScripts.allSatisfy { $0.injectionTime == .atDocumentStart })
  }

  // On iPad the default content mode is desktop, where WebKit ignores -webkit-text-size-adjust
  func testConsentViewRequestsMobileContentMode() {
    let view = makeConsentView(category: .large)
    let webView = view.view() as! WKWebView
    XCTAssertEqual(webView.configuration.defaultWebpagePreferences.preferredContentMode, .mobile)
  }

  func testConsentViewScalesRenderedFontSize() {
    let view = makeConsentView(category: .accessibilityExtraExtraExtraLarge)
    let webView = view.view() as! WKWebView
    loadPage(in: webView)
    var fontSize: String?
    let read = expectation(description: "font size read")
    webView.evaluateJavaScript("getComputedStyle(document.querySelector('p')).fontSize") { value, _ in
      fontSize = value as? String
      read.fulfill()
    }
    wait(for: [read], timeout: 10)
    let percent = AxeptioConsentWebView.textSizePercent(for: .accessibilityExtraExtraExtraLarge)
    let expected = 16 * Double(percent) / 100
    let actual = Double(fontSize?.replacingOccurrences(of: "px", with: "") ?? "") ?? 0
    XCTAssertEqual(actual, expected, accuracy: 0.5, "rendered font size \(fontSize ?? "nil")")
  }

  func testDeallocatedViewStopsObservingTextSize() {
    weak var released: AxeptioConsentWebView?
    autoreleasepool {
      let view = makeConsentView(category: .large)
      released = view
    }
    XCTAssertNil(released)
    postTextSizeChange(to: .extraLarge)
  }
}

private class LoadDelegate: NSObject, WKNavigationDelegate {
  private let onLoad: () -> Void
  init(onLoad: @escaping () -> Void) { self.onLoad = onLoad }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { onLoad() }
}

