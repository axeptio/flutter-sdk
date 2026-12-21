<img src="https://github.com/user-attachments/assets/e3af712d-45ce-4b80-896e-a8d878bffc51" width="600" height="300"/>



# Axeptio Flutter SDK Documentation


[![License](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT) [![Android SDK Version](https://img.shields.io/badge/Android%20SDK-%3E%3D%2026-blue)](https://developer.android.com/studio) [![iOS Version Support](https://img.shields.io/badge/iOS%20Version-%3E%3D%2015.0-blue)](https://developer.apple.com) [![Axeptio Flutter SDK Version](https://img.shields.io/github/v/release/axeptio/flutter-sdk)](https://github.com/axeptio/flutter-sdk/releases) [![Flutter Version](https://img.shields.io/badge/flutter-%3E%3D%203.3.0-blue)](https://flutter.dev) [![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/axeptio/flutter-sdk/pulls)

> **Status: LTS.** 3.1.2 is the long-term-support version of the Flutter SDK: it works, but known bugs are not always fixed and it gets no new features. Versions older than 3.1.1 (2.x included) are deprecated: upgrade at least to 3.1.1.
> The supported way to collect consent in a Flutter app is the headless API: see the [Flutter section of the integration guide](https://github.com/axeptio/headless-cmp-client/blob/master/docs/guides/headless-other.md#flutter). The rest of this README documents the 3.1.2 LTS SDK, for apps that already use it.

> **Upgrading from 2.x?** 2.x is deprecated. See the [2.0.19 README](https://github.com/axeptio/flutter-sdk/blob/2.0.19/README.md) — it uses native iOS/Android SDKs and requires Maven/CocoaPods credentials. Version 3.x is a pure Flutter WebView implementation with no native SDK dependencies.





This repository documents the integration of the **Axeptio Flutter SDK** (LTS 3.1.2), a WebView-based SDK for brands and publishers. Use it only to maintain an app that already depends on `axeptio_sdk`. For a new integration, use the headless API: see the [Flutter section of the integration guide](https://github.com/axeptio/headless-cmp-client/blob/master/docs/guides/headless-other.md#flutter).
<br><br>
## Table of Contents
1. [Setup and Installation](#setup-and-installation)
   - [Android Setup](#android-setup)
   - [iOS Setup](#ios-setup)
2. [SDK Initialization](#sdk-initialization)
3. [App Tracking Transparency (ATT) Integration](#app-tracking-transparency-att-integration)
4. [SDK and Mobile App Responsibilities](#sdk-and-mobile-app-responsibilities)
5. [Retrieving and Managing Stored Consents](#retrieving-and-managing-stored-consents)
6. [TCF (Transparency & Consent Framework) Vendor Management](#tcf-transparency--consent-framework-vendor-management)
7. [TCF Global Vendor List (GVL) Integration](#tcf-global-vendor-list-gvl-integration)
   - [Loading the Global Vendor List](#loading-the-global-vendor-list)
   - [Getting Vendor Names](#getting-vendor-names)
   - [Enhanced Consent Data with Names](#enhanced-consent-data-with-names)
   - [Cache Management](#cache-management)
   - [Error Handling](#error-handling)
8. [Displaying the Consent Popup on Demand](#displaying-the-consent-popup-on-demand)
9. [Sharing Consents with Web Views](#sharing-consents-with-web-views)
10. [Clearing User Consent](#clearing-user-consent)
11. [Event Handling and Customization](#event-handling-and-customization)
    - [Event Source Identification](#event-source-identification)
12. [Exception Handling](#exception-handling)
13. [Testing and Development](#testing-and-development)
14. [Local Test](#local-test)
<br><br><br>
## Setup and Installation
> **Legacy path (LTS 3.1.2).** The steps below are for apps that already use `axeptio_sdk`. The supported path for a new integration is the headless API: see the [Flutter section of the integration guide](https://github.com/axeptio/headless-cmp-client/blob/master/docs/guides/headless-other.md#flutter).

To add the LTS SDK to an existing Flutter project, run the following command in your terminal:
```bash
flutter pub add axeptio_sdk
```
This command will automatically add the `axeptio_sdk` dependency to your `pubspec.yaml` file and download the latest available version. After running this command, the SDK will be ready for use in your Flutter project.

Alternatively, you can manually add the dependency to your `pubspec.yaml` under the dependencies section:
```yaml
dependencies:
  flutter:
    sdk: flutter
  axeptio_sdk: ^3.1.2
```

### Navigator Key Setup
The SDK presents its consent UI by pushing a route onto your app's navigator. You must provide a
`GlobalKey<NavigatorState>` before calling `initialize`:

```dart
void main() {
  AxeptioSdk.navigatorKey = GlobalKey<NavigatorState>();
  runApp(MaterialApp(
    navigatorKey: AxeptioSdk.navigatorKey,
    // ...
  ));
}
```

### Android Setup
##### Minimum SDK Version
To ensure compatibility with the Axeptio SDK, the **minimum SDK** version for your Flutter project must be set to **API level 26** (Android 8.0 Oreo) or higher. To verify and update this setting, open your project's `android/app/build.gradle` file and check the following:
```gradle
android {
    defaultConfig {
        minSdkVersion 26 // Ensure this is set to 26 or higher
    }
}
```

No additional Maven repository or credentials are required — the SDK is published on pub.dev.

### iOS Setup
##### Minimum iOS Version
The Axeptio SDK supports **iOS versions 15.0 and higher**. To ensure compatibility with the SDK, make sure your project is set to support at least iOS 15.0. To check or update the minimum iOS version, open the `ios/Podfile` and ensure the following line is present:

```ruby
platform :ios, '15.0'
```
This ensures that your app targets devices running iOS 15 or later.

##### Swift Package Manager
The iOS plugin supports both CocoaPods and Swift Package Manager. With SPM enabled (`flutter config --enable-swift-package-manager`), set the minimum deployment target to iOS 15.0 in your Xcode project instead of the `Podfile`.

##### Dynamic Type
The iOS consent WebView follows the user's system text size (Settings → Accessibility → Larger Text). The consent UI's text scales with the body font ratio, from 100% at the default size up to about 312% at the largest accessibility size, and rescales while open if the user changes the setting. Check that your layout around the SDK still fits at large sizes.

<br><br><br>
## SDK Initialization
> **Legacy path (LTS 3.1.2).** `initialize` and `setupUI` belong to the WebView-based LTS SDK. For a new integration, use the headless API: see the [Flutter section of the integration guide](https://github.com/axeptio/headless-cmp-client/blob/master/docs/guides/headless-other.md#flutter).

To initialize the Axeptio SDK on app startup, select either **brands** or **publishers** depending on your use case. The SDK is `initialized` through the AxeptioService enum and requires your `client_id`, `cookies_version`, and optionally a `consent_token`.

### Brands

```dart
final axeptioSdkPlugin = AxeptioSdk();
await axeptioSdkPlugin.initialize(
    AxeptioService.brands, // Choose either brands or publishers
    "your_client_id",  // Your client ID
    "your_cookies_version",  // Version of your cookies policy
    "optional_consent_token",  // Optionally pass a consent token for existing user consent
);
await axeptioSdkPlugin.setupUI();  // Setup the UI for consent management
```

### Publisher (TCF)

```dart
final axeptioSdkPlugin = AxeptioSdk();
await axeptioSdkPlugin.initialize(
    AxeptioService.publishers, // Choose either brands or publishers
    "your_client_id",  // Your client ID
    "your_cookies_version",  // Version of your cookies policy
    "optional_consent_token",  // Optionally pass a consent token for existing user consent
);
await axeptioSdkPlugin.setupUI();  // Setup the UI for consent management
```

The **setupUI()** function will display the consent management UI once initialized.
<br><br><br>
## App Tracking Transparency (ATT) Integration
The **Axeptio SDK** does not manage **App Tracking Transparency** (ATT) permissions. It is the responsibility of the host app to manage the **ATT** flow, ensuring that the user is prompted before consent management is handled by the SDK.
##### Steps for Integrating ATT with Axeptio SDK:
1. **Add Permission Description in `Info.plist`:**
In your iOS project, add the following key to `Info.plist` to explain why the app requires user tracking:
```xml
<key>NSUserTrackingUsageDescription</key>
<string>Explain why you need user tracking</string>
```
2. **Install App Tracking Transparency Plugin:**
```bash
flutter pub add app_tracking_transparency
```
3. **Request Tracking Authorization:**
Use the **AppTrackingTransparency** plugin to request permission before initializing the **Axeptio SDK's** consent UI. The flow checks the user’s status and takes appropriate actions based on their choice.
```dart
try {
  TrackingStatus status = await AppTrackingTransparency.trackingAuthorizationStatus;

  // If the status is not determined, show the system's ATT request dialog
  if (status == TrackingStatus.notDetermined) {
    status = await AppTrackingTransparency.requestTrackingAuthorization();
  }

  // If the user denied tracking, update consent status accordingly
  if (status == TrackingStatus.denied) {
    await axeptioSdkPlugin.setUserDeniedTracking();
  } else {
    // Proceed with the consent UI setup
    await axeptioSdkPlugin.setupUI();
  }
} on PlatformException {
  // On Android, skip ATT dialog and proceed with the UI setup directly
  await axeptioSdkPlugin.setupUI();
}
```
<br><br><br>
## SDK and Mobile App Responsibilities

The Axeptio SDK and your mobile application each have distinct responsibilities in the consent management process:

#### Mobile App Responsibilities:

1. **Implementing ATT Flow**
   Your app must handle the App Tracking Transparency (ATT) permission request and manage the display of the ATT prompt at the appropriate time relative to the Axeptio CMP.

2. **Privacy Declaration**
   The app must declare data collection practices accurately in App Store privacy labels.

3. **Handling SDK Events**
   The app should listen for events triggered by the SDK and adjust its behavior based on user consent status.

#### Axeptio SDK Responsibilities:

1. **Consent Management UI**
   The SDK is responsible for displaying the consent management interface.

2. **Storing and Managing User Consent**
   It stores and manages consent choices across sessions.

3. **API Integration**
   The SDK communicates user consent status through its API endpoints.

**Note:** The SDK does not manage ATT permissions. You must handle this separately as shown above.

<br><br><br>
## Retrieving and Managing Stored Consents

To retrieve stored consent choices, use **UserDefaults** (iOS) with the `shared_preferences` package.

##### Dart Example

```dart
import 'package:shared_preferences/shared_preferences.dart';

// Access stored consents
SharedPreferences prefs = await SharedPreferences.getInstance();
String userConsent = prefs.getString('axeptio_consent');
```
To retrieve stored consent choices, you can access the native preferences directly through the SDK using the following method:

```dart
import 'package:axeptio_sdk/axeptio_sdk.dart';

final result = await NativeDefaultPreferences.getDefaultPreference(
  "axeptio_cookies",
);
print(result);
```
You can use any of the following keys depending on your needs:

##### Brand Keys
```dart
// Access brand-specific consent data
final cookies = await NativeDefaultPreferences.getDefaultPreference('axeptio_cookies');
final allVendors = await NativeDefaultPreferences.getDefaultPreference('axeptio_all_vendors');
final authorizedVendors = await NativeDefaultPreferences.getDefaultPreference('axeptio_authorized_vendors');
```

##### TCF Keys
```dart
// Access TCF (Transparency & Consent Framework) data
final tcString = await NativeDefaultPreferences.getDefaultPreference('IABTCF_TCString');
final vendorConsents = await NativeDefaultPreferences.getDefaultPreference('IABTCF_VendorConsents');
final gdprApplies = await NativeDefaultPreferences.getDefaultPreference('IABTCF_gdprApplies');
```

##### Bulk Operations
```dart
// Get multiple preferences at once
final preferences = await NativeDefaultPreferences.getDefaultPreferences([
  'IABTCF_TCString',
  'axeptio_cookies',
  'IABTCF_gdprApplies'
]);

// Get all available preferences
final allPrefs = await NativeDefaultPreferences.getAllDefaultPreferences();
```

##### Available Keys
All supported preference keys are available as static lists:
```dart
// Access predefined key lists
print('Brand keys: ${NativeDefaultPreferences.brandKeys}');
print('TCF keys: ${NativeDefaultPreferences.tcfKeys}');
print('All supported keys: ${NativeDefaultPreferences.allKeys}');
```
> ℹ️ **Note:** Consent data is stored via Flutter's `shared_preferences` and is directly accessible using `getConsentSavedData()`.

<br><br><br>
## TCF (Transparency & Consent Framework) Vendor Management

The Axeptio SDK provides comprehensive **TCF (Transparency & Consent Framework)** vendor consent management APIs, allowing you to programmatically access and analyze user consent decisions for individual vendors.

> 📱 **Platform Support**: Available on **both iOS and Android** platforms.

### Available APIs

#### Get All Vendor Consents
Returns a complete mapping of vendor IDs to their consent status:

```dart
import 'package:axeptio_sdk/axeptio_sdk.dart';

// Get all vendor consents as a map
Map<int, bool> vendorConsents = await axeptioSdk.getVendorConsents();

// Example output: {1: true, 2: false, 50: true, 755: false}
print('Total vendors: ${vendorConsents.length}');

// Iterate through all vendor consents
vendorConsents.forEach((vendorId, isConsented) {
  print('Vendor $vendorId: ${isConsented ? "Consented" : "Refused"}');
});
```

#### Get Consented Vendors
Returns a list of vendor IDs that have been granted consent:

```dart
// Get list of consented vendor IDs
List<int> consentedVendors = await axeptioSdk.getConsentedVendors();

print('Consented vendors: $consentedVendors');
print('Number of consented vendors: ${consentedVendors.length}');

// Check if specific vendors are in the consented list
if (consentedVendors.contains(1)) {
  print('Google (Vendor ID 1) has consent');
}
```

#### Get Refused Vendors
Returns a list of vendor IDs that have been refused consent:

```dart
// Get list of refused vendor IDs
List<int> refusedVendors = await axeptioSdk.getRefusedVendors();

print('Refused vendors: $refusedVendors');
print('Number of refused vendors: ${refusedVendors.length}');
```

#### Check Individual Vendor Consent
Check the consent status of a specific vendor:

```dart
// Check consent for specific vendor IDs
bool googleConsent = await axeptioSdk.isVendorConsented(1);    // Google
bool facebookConsent = await axeptioSdk.isVendorConsented(2);  // Facebook
bool appleConsent = await axeptioSdk.isVendorConsented(755);   // Apple

print('Google consent: ${googleConsent ? "✅ Granted" : "❌ Refused"}');
print('Facebook consent: ${facebookConsent ? "✅ Granted" : "❌ Refused"}');
print('Apple consent: ${appleConsent ? "✅ Granted" : "❌ Refused"}');
```

### Practical Usage Examples

#### Conditional Feature Loading
```dart
Future<void> loadFeatureBasedOnConsent() async {
  // Check if advertising vendor has consent
  bool adConsentGranted = await axeptioSdk.isVendorConsented(50);

  if (adConsentGranted) {
    // Load advertising SDK
    await initializeAdvertisingSDK();
  } else {
    print('Advertising consent not granted - skipping ad initialization');
  }
}
```

#### Vendor Consent Analytics
```dart
Future<void> analyzeVendorConsents() async {
  // Get comprehensive vendor consent data
  Map<int, bool> allConsents = await axeptioSdk.getVendorConsents();
  List<int> consented = await axeptioSdk.getConsentedVendors();
  List<int> refused = await axeptioSdk.getRefusedVendors();

  // Calculate consent statistics
  double consentRate = consented.length / allConsents.length;

  print('📊 Consent Analytics:');
  print('Total vendors: ${allConsents.length}');
  print('Consented: ${consented.length}');
  print('Refused: ${refused.length}');
  print('Consent rate: ${(consentRate * 100).toStringAsFixed(1)}%');

  // Log specific vendor categories
  List<int> adTechVendors = [1, 2, 50, 100]; // Example ad tech vendor IDs
  List<int> consentedAdTech = adTechVendors.where(
    (id) => consented.contains(id)
  ).toList();

  print('Ad Tech vendors consented: $consentedAdTech');
}
```

#### Integration with Privacy Settings UI
```dart
Widget buildVendorConsentList() {
  return FutureBuilder<Map<int, bool>>(
    future: axeptioSdk.getVendorConsents(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return CircularProgressIndicator();

      final vendorConsents = snapshot.data!;

      return ListView.builder(
        itemCount: vendorConsents.length,
        itemBuilder: (context, index) {
          final vendorId = vendorConsents.keys.elementAt(index);
          final isConsented = vendorConsents[vendorId]!;

          return ListTile(
            title: Text('Vendor $vendorId'),
            trailing: Icon(
              isConsented ? Icons.check_circle : Icons.cancel,
              color: isConsented ? Colors.green : Colors.red,
            ),
            subtitle: Text(isConsented ? 'Consented' : 'Refused'),
          );
        },
      );
    },
  );
}
```

### Error Handling

The vendor consent APIs include built-in error handling:

```dart
Future<void> safeVendorConsentCheck() async {
  try {
    // APIs return empty collections on error (never null)
    Map<int, bool> consents = await axeptioSdk.getVendorConsents();

    if (consents.isEmpty) {
      print('No vendor consent data available');
      // Handle case where no consent data exists
    } else {
      print('Successfully retrieved ${consents.length} vendor consents');
    }
  } catch (e) {
    print('Error retrieving vendor consents: $e');
    // Handle any unexpected errors
  }
}
```

### Platform Compatibility

| Method | iOS | Android |
|--------|-----|---------|
| `getVendorConsents()` | ✅ Available | ✅ Available |
| `getConsentedVendors()` | ✅ Available | ✅ Available |
| `getRefusedVendors()` | ✅ Available | ✅ Available |
| `isVendorConsented()` | ✅ Available | ✅ Available |

> 📝 **Note**: All vendor consent APIs are fully supported on both iOS and Android platforms.

<br><br><br>
## Displaying the Consent Popup on Demand
If needed, you can display the consent popup manually by calling the following method:
```dart
axeptioSdk.showConsentScreen();
```
This is useful if you want to show the popup at a specific moment based on app flow or user behavior.

<br><br><br>
## Sharing Consents with Web Views
The SDK can share the user's consent with your website, in both directions. It works for both services, **brands** (`AxeptioService.brands`) and **publishers** (`AxeptioService.publishers`): the SDK appends the token and sends the consent proof for either service.

The consent travels as a token in the `axeptio_token` URL parameter. The Axeptio widget on your website reads it and restores the consent saved in the app, so the banner does not show again.

### Conditions for a restore
A consent is restored only when all of these hold:
- **Same project:** the app's `client_id` is your website's project ID.
- **Same configuration:** the app's `cookies_version` names the cookie configuration your website loads. Two different configurations never match, even with the same token.
- **Production:** your website loads the production Axeptio widget. The SDK always uses the production widget.
- **Not opt-out:** your website's consent mode is not `opt_out`. In that mode the widget does not restore from a token.

### App to Web
Append the **Axeptio token** to the URL as a query parameter. `axeptioToken` is `null` while the SDK has no token.
```dart
final token = await axeptioSdk.axeptioToken;
if (token != null) {
  final url = await axeptioSdk.appendAxeptioTokenURL(
    "https://myurl.com",
    token,
  );
  // Will return: https://myurl.com?axeptio_token=[token]
}
```

### Web to App
Pass the token of your website's visitor as the fourth argument of `initialize`. The widget in the app then restores the consent given on the website. The conditions above apply.

Your website has to hand the token to the app, for example in a deep link. The Brands widget stores it as `$$token` in the `axeptio_cookies` cookie; the TCF widget stores it as `_ax_token` in `localStorage`.
```dart
await axeptioSdk.initialize(
  AxeptioService.brands, // or AxeptioService.publishers
  "your_client_id",
  "your_cookies_version",
  tokenFromWebsite,
);
```
<br><br><br>

## Clearing User Consent
If necessary, you can clear the user’s consent choices by invoking the following method:
```dart
axeptioSdk.clearConsent();
```
This will reset the consent status, allowing the user to be prompted for consent again.

<br><br><br>

## Event Handling and Customization
The **Axeptio SDK** triggers various events that notify your app when the user takes specific actions related to consent. Use the `AxeptioEventListener` class to listen for these events and handle them as needed.
##### Example Event Listener Implementation:
```dart
var listener = AxeptioEventListener();

// Event triggered when the user closes the consent popup
listener.onPopupClosedEvent = () {
  // Retrieve consents from SharedPreferences/UserDefaults
  // Handle actions based on the user's consent preferences
};

// Event triggered when Google Consent Mode is updated
listener.onGoogleConsentModeUpdate = (consents) {
  // Handle updates to Google Consent Mode status
  // Perform specific actions based on updated consents
};

// Event triggered when an async error occurs (e.g. network failure)
listener.onError = (error) {
  // Handle SDK errors
  print('Axeptio error: $error');
};

// Add and remove event listeners as necessary
var axeptioSdk = AxeptioSdk();
axeptioSdkPlugin.addEventListener(listener);
axeptioSdkPlugin.removeEventListener(listener);
```
<br><br><br>

### Event Source Identification

Events sent from the SDK (including those triggered via the internal WebView) include an `event_source` value to distinguish between App and Web contexts. This ensures analytics and KPIs are correctly attributed in the Axeptio back office.

The following values are used:

- `sdk-app-tcf`: TCF popup inside mobile apps.
- `sdk-web-tcf`: TCF popup in web browsers.
- `sdk-app-brands`: Brands widget loaded in apps.
- `sdk-web`: Brands widget on websites.

This tagging is handled automatically by the native SDK components used under the hood in the Flutter module.
<br><br><br>

## Exception Handling

The SDK uses a typed exception hierarchy. All exceptions extend `AxeptioException`:

| Exception | When thrown |
|-----------|-----------|
| `AxeptioNotInitializedException` | Methods called before `initialize()` |
| `AxeptioConsentException` | Consent data operations fail |
| `AxeptioNetworkException` | Network failures (includes optional `statusCode`) |
| `AxeptioStorageException` | SharedPreferences operations fail |

### Catching Exceptions
```dart
try {
  await axeptioSdkPlugin.setupUI();
} on AxeptioNotInitializedException catch (e) {
  print('SDK not initialized: $e');
} on AxeptioException catch (e) {
  print('Axeptio error: $e');
}
```

### Async Errors via onError
Errors that occur asynchronously (e.g. WebView network failures) are delivered through `AxeptioEventListener.onError`:

```dart
listener.onError = (error) {
  print('Async error: $error');
};
```
<br><br><br>

## TCF Global Vendor List (GVL) Integration

The Axeptio SDK provides comprehensive **Global Vendor List (GVL) integration** for resolving TCF vendor IDs to human-readable vendor names. This feature bridges the gap between numeric vendor IDs and user-friendly vendor information.

> 📱 **Platform Support**: Available on **both iOS and Android** platforms.
> 🌐 **Data Source**: Fetches from the official IAB Global Vendor List API

### Key Features

- **🔄 Automatic Caching**: 7-day intelligent caching with background refresh
- **⚡ High Performance**: Optimized memory usage and fast lookups
- **🌐 Offline Support**: Graceful fallback when network unavailable
- **🎯 Flexible APIs**: Individual and bulk vendor name resolution
- **🛡️ Error Handling**: Robust error handling with fallback mechanisms

### Loading the Global Vendor List

Before using vendor name resolution, load the GVL data:

```dart
import 'package:axeptio_sdk/axeptio_sdk.dart';

// Load latest GVL version
final success = await axeptioSdk.loadGVL();
if (success) {
  print('✅ GVL loaded successfully');
} else {
  print('❌ Failed to load GVL');
}

// Load specific GVL version (optional)
final loaded = await axeptioSdk.loadGVL(gvlVersion: "123");
```

### Getting Vendor Names

#### Single Vendor Name Resolution
```dart
// Get human-readable name for a vendor ID
final vendorName = await axeptioSdk.getVendorName(755);
print('Vendor 755: $vendorName'); // e.g., "Vendor 755: Microsoft"

// Handle missing vendors gracefully
final unknownVendor = await axeptioSdk.getVendorName(99999);
if (unknownVendor != null) {
  print('Found: $unknownVendor');
} else {
  print('Vendor not found in GVL');
}
```

#### Bulk Vendor Name Resolution
```dart
// Get names for multiple vendor IDs efficiently
final vendorIds = [1, 2, 755, 5175, 8690];
final vendorNames = await axeptioSdk.getVendorNames(vendorIds);

vendorNames.forEach((id, name) {
  print('Vendor $id: $name');
});

// Example output:
// Vendor 1: Google LLC
// Vendor 2: Facebook Inc.
// Vendor 755: Microsoft Corporation
// Vendor 5175: Apple Inc.
```

### Enhanced Consent Data with Names

Get comprehensive vendor information including consent status and detailed vendor data:

```dart
// Get complete vendor information with consent status
final vendorInfos = await axeptioSdk.getVendorConsentsWithNames();

vendorInfos.forEach((id, info) {
  print('${info.name}: ${info.consented ? "✅" : "❌"}');
  print('  Purposes: ${info.purposes}');
  print('  Uses cookies: ${info.usesCookies}');
  print('  Policy: ${info.policyUrl ?? "Not provided"}');
});
```

### Cache Management

Control GVL caching behavior for optimal performance:

```dart
// Check if GVL is currently loaded
final isLoaded = await axeptioSdk.isGVLLoaded();
print('GVL loaded: $isLoaded');

// Get current GVL version
final version = await axeptioSdk.getGVLVersion();
print('Current GVL version: ${version ?? "Not loaded"}');

// Clear GVL data from memory (preserves cache)
await axeptioSdk.unloadGVL();

// Clear all cached GVL data (forces fresh download)
await axeptioSdk.clearGVL();
```

### Error Handling

```dart
Future<Map<int, String>> safeGetVendorNames(List<int> vendorIds) async {
  try {
    // Ensure GVL is loaded
    if (!await axeptioSdk.isGVLLoaded()) {
      final loaded = await axeptioSdk.loadGVL();
      if (!loaded) {
        return <int, String>{}; // Return empty map on failure
      }
    }

    return await axeptioSdk.getVendorNames(vendorIds);
  } catch (e) {
    print('Error getting vendor names: $e');
    // Fallback to generic names
    return Map.fromEntries(
      vendorIds.map((id) => MapEntry(id, 'Vendor $id'))
    );
  }
}
```

<br><br><br>

## Testing and Development

The Axeptio Flutter SDK includes comprehensive test coverage to ensure reliability and catch regressions.

### Current Test Coverage
- **Coverage**: 95.1% (lines covered)
- **Target**: 94% coverage requirement (current: 95.1%)
- **Tests**: 378 comprehensive tests
- **Status**: Coverage meets target

[![Test Coverage](https://img.shields.io/badge/coverage-95.1%25-brightgreen)](TESTING.md)

### Quick Testing Commands

```bash
# Run all tests
flutter test

# Run tests with coverage report
flutter test --coverage

# Run specific test category
flutter test test/events/
flutter test test/model/
flutter test test/preferences/
```

### Test Structure
Our test suite is organized into logical components:
- **Core SDK Tests**: Initialization, UI management, consent handling
- **Method Channel Tests**: Platform communication and vendor consent APIs
- **Event System Tests**: Event listeners and callback handling
- **Model Tests**: Data validation and type conversion
- **Native Preferences Tests**: Cross-platform preference access

### For Contributors
- **Required**: All new features must include comprehensive tests
- **Coverage**: Maintain or improve overall test coverage
- **Patterns**: Follow established mock platform and testing patterns
- **Validation**: All tests must pass before PR acceptance

For detailed testing information, patterns, and coverage improvement strategies, see [TESTING.md](TESTING.md).

<br><br><br>

## Local Test

### To test a bug fix
1. Clone the `flutter-sdk` repository.
2. Switch to the branch you want to test.
3. Configure the widget in the sample app for either **iOS** or **Android**.

### To test the version in production
- Checkout the master branch.

### Configure the example app
Edit `example/lib/main.dart` to set your project ID and cookies version:
```dart
static const String _defaultClientId = 'your_client_id';
static const String _defaultVersion = 'your_cookies_version';
static const AxeptioService _defaultService = AxeptioService.brands; // or .publishers
```

Then run:
```bash
cd example
flutter run
```

No Maven credentials or CocoaPods setup is required — v3.x uses a pure Flutter WebView implementation.

<br><br><br>

By following this guide, you'll be able to integrate the Axeptio Flutter SDK effectively into your app, providing comprehensive consent management and ensuring compliance with privacy regulations.

For advanced configurations and further documentation, please refer to the official [Axeptio documentation](https://support.axeptio.eu/hc/en-gb).
We hope this guide helps you get started with the Axeptio Flutter SDK. Good luck with your integration, and thank you for choosing Axeptio!
