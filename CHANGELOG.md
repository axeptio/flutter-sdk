## 3.1.3 - 2026-12-21

### 🛠 Maintenance

- Release: the package is published to pub.dev with automated publishing (GitHub OIDC) instead of stored tokens, gated by the `pub.dev` environment; no SDK code changes (#127)
- Release: the publish job fails when the version does not appear on pub.dev (#126)
- Example: lockfiles regenerated with Flutter 3.29.3 (#127)

## 3.1.2 - 2026-12-21

### 🔧 Fixes

- iOS: the consent banner text follows the system text size (Dynamic Type), up to the largest accessibility size, and rescales while the banner is open; on iPad the WebView requests mobile content mode so the scaling applies there too (SUP-1391, #120)

### 🛠 Maintenance

- CI: an iOS XCTest job runs the `RunnerTests` suite on a macOS runner for every PR (#120)
- CI: GitHub Actions are pinned to commit SHAs, Dependabot updates them, and workflow inputs reach scripts through `env`

## 3.1.1 - 2026-11-03

### 🔧 Fixes

- iOS, brands mode: `showConsentScreen()` after a choice keeps the consent UI open instead of closing after ~1 s and re-uploading the stored consent; the stored widget cookies are seeded into the WebView before it loads (SUP-1282)

## 3.1.0

### ✨ New Features

- **Swift Package Manager**: The iOS plugin ships a `Package.swift`; the CocoaPods podspec still works (#103)

### 🔧 Fixes

- Brands mode: consent proof (`consent:saved`) and `analytics:collect` events are uploaded again, persisted and retried until accepted (#102)
- Google Consent Mode: `"granted"` now maps to `true` (#102)
- Brands mode: the consent screen is shown once, reading `axeptio_cookies` instead of the TCF string (#102, supersedes #97)
- Brands mode: the page token `AX_CLIENT_TOKEN` is persisted (#102, covers #98)
- Android: the consent bridge and `localStorage` values are injected at document start via `androidx.webkit` (#103)
- The consent cover video autoplays muted inline on iOS and Android (#105, supersedes #99, thanks to ybeshkarov)

### 🛠 Maintenance

- Release tooling simplified; publishing fails when `pubspec.yaml` differs from the release tag (#101)

## 3.0.0

### 🚨 Breaking Changes

- **`navigatorKey` is now required** for the consent UI to function. Set it before calling
  `initialize`:
  ```dart
  AxeptioSdk.navigatorKey = GlobalKey<NavigatorState>();
  // Pass it to MaterialApp:
  MaterialApp(navigatorKey: AxeptioSdk.navigatorKey, ...)
  ```
- Native iOS and Android Axeptio SDKs have been **removed**. Consent is now managed entirely
  through a pure Flutter WebView implementation. No Maven credentials or CocoaPods setup is
  required.
- The `_ax_token` SharedPreferences key is replaced by `AX_CLIENT_TOKEN`. Existing stored tokens
  are read transparently during migration.
- `MethodChannelAxeptioSdk` removed from public API (was deprecated)
- `showConsentScreen()` / `setupUI()` now throw `AxeptioNotInitializedException` instead of returning silently
- `AxeptioEventListener` has new `onError` callback for async error notification

### ✨ New Features

- **Native iOS WKWebView**: Replace `webview_flutter` with native WKWebView PlatformView for reliable JS injection timing
- **Android consent webview**: Add Android support using `webview_flutter` with JS channel bridge and polyfill
- **Typed exception hierarchy**: `AxeptioNotInitializedException`, `AxeptioConsentException`, `AxeptioNetworkException`, `AxeptioStorageException` — replaces 27 silent error sites
- **JS bridge message parser**: Critical consent parsing logic extracted into testable `JsBridgeMessageParser` with per-event schema validation
- **WebView network failure detection**: `onWebResourceError`/`onHttpError` routed through `AxeptioEventListener.onError`

### 🔧 Fixes

- Inject localStorage values in `onPageStarted` (before page scripts run) instead of `onPageFinished`
- `appendAxeptioTokenURL` now only appends `axeptio_token`, not `clientId`/`cookiesVersion`
- `showConsentScreen` now awaits until the consent screen is dismissed
- `AxeptioSdk.navigatorKey` setter rejects `null` (throws `ArgumentError`)
- Transparent route overlay for consent webview on both platforms
- Handle unsupported platforms (web, macOS, Linux, Windows) with error callback and route close
- Defer Google Mobile Ads initialization in example app to prevent Dart event loop freeze
- Use nonPersistent data store on iOS for fresh consent state each load
- Restrict WebView navigation to consent host only (matching iOS behavior)
- Reset script injection flag on each navigation for proper re-injection

### 🗑 Removed

- Deleted deprecated `MethodChannelAxeptioSdk` (210 lines)
- Deleted native event stream handlers (iOS/Android) and `ModelHelper` stub

## 2.0.18

### ✨ New Features
- **Flutter-Native GVL Service**: Complete Global Vendor List integration implemented in pure Dart/Flutter
  - `loadGVL()`: Download and cache IAB Global Vendor List from https://static.axept.io/gvl/vendor-list.json
  - `getVendorName(vendorId)`: Get individual vendor name by ID with intelligent fallbacks
  - `getVendorNames(vendorIds[])`: Get multiple vendor names efficiently
  - `getVendorConsentsWithNames()`: Enhanced consent data combining platform consent with GVL names
  - `unloadGVL()`, `clearGVL()`: Memory and cache management for GVL data
  - `isGVLLoaded()`, `getGVLVersion()`: Status and version information
- **VendorInfo Model**: Comprehensive vendor information class with purposes, features, and metadata
- **Smart Caching**: 7-day local storage with SharedPreferences and automatic cache invalidation
- **Zero Native Dependencies**: Pure Flutter implementation eliminates platform-specific GVL code

### 🎛️ Enhanced Example App
- **Advanced GVL Management UI**: Comprehensive interface for testing all GVL features
- **Real-time Vendor Analytics**: Live vendor consent visualization with names
- **Interactive Controls**: Load/unload/clear GVL operations with status feedback
- **Performance Monitoring**: GVL loading status, version tracking, and error reporting

### 🧪 Testing Improvements
- **100% Test Success Rate**: All 163 tests passing with real GVL API integration
- **Real Data Testing**: Tests use actual GVL data (1372+ vendors) instead of mocks
- **Comprehensive Coverage**: Unit, integration, and error handling tests for all GVL features

### 🔧 Technical Architecture
- **HTTP Client Integration**: Direct API calls with proper error handling and timeouts
- **Memory Optimization**: Efficient loading and unloading of large vendor datasets (1372+ vendors)
- **Platform Interface Cleanup**: Removed complex GVL method signatures from native bridges
- **Backward Compatibility**: All existing APIs maintained, zero breaking changes

### 📚 Documentation
- Enhanced README with GVL integration examples
- Comprehensive API documentation for all new methods
- Example app serves as complete integration reference

## 2.0.17

- Update example app with improved user interface and functionality.
- Enhance configuration screen with better validation and user feedback.
- Improve vendor data service with real-time updates and analytics.
- Add comprehensive TCF vendor management UI with detailed consent tracking.
- Enhanced debug information display with proper scrolling and formatting.

## 2.0.16

- Implement manual workflow dispatch for publishing workflows.
- Add comprehensive changelog validation to prevent publishing without documentation.
- Align dry-run-publish.yml to use release tag logic instead of pubspec.yaml.
- Update release process to require manual workflow execution for better control.

## 2.0.15

- Fix iOS bridge type casting issue for vendor consent APIs.
- Resolve 'String' is not subtype of 'Map<dynamic, dynamic>' error in getVendorConsents.
- Add proper handling for [Int: Bool] dictionary conversion in iOS sanitizeForFlutter.
- Improve method channel bridge reliability for TCF vendor APIs.

## 2.0.12

- Update iOS Axeptio SDK to 2.0.15.
- Update Android Axeptio SDK to 2.0.8.
- Add comprehensive TCF vendor consent management APIs (iOS & Android).
  - `getVendorConsents()`: Get all vendor consents as Map<int, bool>
  - `getConsentedVendors()`: Get list of consented vendor IDs
  - `getRefusedVendors()`: Get list of refused vendor IDs
  - `isVendorConsented(vendorId)`: Check specific vendor consent status
- Add extensive README documentation with TCF vendor management examples.
- Add TCF vendor consent demo in example app with detailed logging.
- Fix GitHub Package Registry credentials configuration in example project.

## 2.0.11

- Add NativeDefaultPreferences class for cross-platform access to native consent preferences (MSK-76).
- Provide unified API to access TCF data, brand preferences, and custom vendor information.
- Support bulk operations and comprehensive preference key access.
- Update documentation with correct import paths and usage examples.

## 2.0.10

- Fix iOS crash when calling getConsentSavedData due to NSDate serialization error (MSK-81).
- Add error handling to gracefully handle iOS date serialization issues.


## 2.0.9

- Update iOS Axeptio SDK to 2.0.13 and Android SDK to 2.0.7.
- Expose method to fetch vendor consent debug info.

## 2.0.8

Docs and sample apps improvements.

## 2.0.7

Update to iOSAxeptio SDK 2.0.7 and Android SDK 2.0.6

## 2.0.5

Update to iOSAxeptio SDK 2.0.5 and Android SDK 2.0.4

## 2.0.4

Update to iOSAxeptio SDK 2.0.4 and Android SDK 2.0.3
Enable user token update

## 2.0.3

Update to iOSAxeptio SDK 2.0.3 and Android SDK 2.0.2
Brands events fix.

## 2.0.2

Update to iOSAxeptio SDK 2.0.2
ATT consent bug fix.

## 2.0.1

Update to Axeptio SDK 2.0.1
Clearing consent and partial consent bug fix.

## 2.0.0

Updated to Axeptio SDK 2.0.0
Manage brands and publishers configuration

## 1.3.1

Fix CMP first show on iOS SDK

## 1.2.1

* Fix xcprivacy in iOS SDK

## 1.2.0

* First release

## 1.0.0-alpha2

* Second alpha

## 1.0.0-alpha

* First alpha
