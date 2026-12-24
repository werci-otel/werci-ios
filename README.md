# Werci iOS SDK

The Werci iOS SDK sends your app's crashes, hangs, errors, logs, screens, taps, HTTP requests and launch times to the
Werci dashboard. This repo distributes it as binary XCFrameworks for Swift Package Manager and CocoaPods.

- iOS 15 or later, Xcode 26 or later
- Latest version: **0.2.1** (each version is a tag of this repo)

| Product | Add it | What it captures |
|---|---|---|
| `Werci` | always | Logs, handled errors, events, breadcrumbs, metrics, screens, taps, HTTP requests, app launch time, Objective-C exceptions; native crashes and hangs through MetricKit on the next launch |
| `WerciCrash` | **recommended** | An in-process crash reporter built on [KSCrash](https://github.com/kstenerud/KSCrash): signals, Mach exceptions, C++/Objective-C exceptions and Swift traps at the moment of the crash; watchdog and out-of-memory terminations; main-thread hangs within the session |
| `WerciReplay` | optional, preview | Session replay: a masked screenshot about once a second, played on the dashboard next to the session (needs a DSN; `options.sessionReplay = WerciSessionReplay(sessionSampleRate:onErrorSampleRate:)`, both 0 by default) |

## Contents

1. [Install](#1-install)
2. [Configure each build](#2-configure-each-build)
3. [Start the SDK](#3-start-the-sdk)
4. [Users](#4-users)
5. [Screens and taps](#5-screens-and-taps)
6. [HTTP requests](#6-http-requests)
7. [Errors, logs, events and metrics](#7-errors-logs-events-and-metrics)
8. [Crashes and hangs](#8-crashes-and-hangs)
9. [Upload dSYMs](#9-upload-dsyms)
10. [Privacy](#10-privacy)
11. [Check the integration](#11-check-the-integration)

## 1. Install

### Swift Package Manager

In Xcode: **File → Add Package Dependencies…**, enter `https://github.com/werci-otel/werci-ios`, choose "Up to Next Major Version" from
`0.2.1`, and add the products `Werci` and `WerciCrash` to your app target.

In a `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/werci-otel/werci-ios", from: "0.2.1"),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "Werci", package: "werci-ios"),
        .product(name: "WerciCrash", package: "werci-ios"),
        // .product(name: "WerciReplay", package: "werci-ios"),   // optional
    ]),
]
```

### CocoaPods

```ruby
target 'YourApp' do
  pod 'Werci',      :git => 'https://github.com/werci-otel/werci-ios.git', :tag => '0.2.1'
  pod 'WerciCrash', :git => 'https://github.com/werci-otel/werci-ios.git', :tag => '0.2.1'
  # pod 'WerciReplay', :git => 'https://github.com/werci-otel/werci-ios.git', :tag => '0.2.1'   # optional
end

# Xcode 27 builds iOS 15+ only, and KSCrash declares iOS 12: raise every pod to the app's minimum.
APP_MIN = '15.0'   # = your app's platform :ios
post_install do |installer|
  installer.pods_project.targets.each do |t|
    t.build_configurations.each do |c|
      c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = APP_MIN if c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'].to_f < APP_MIN.to_f
    end
  end
end
```

Use the same tag on every line. Works with and without `use_frameworks!` (dynamic or static).

`Werci` is a dynamic framework that Xcode embeds in your app. `WerciCrash` is linked statically into your app, and
KSCrash comes from your package manager: if your app already uses KSCrash, keep a version that both accept (2.6.x).

**Updating:** change the version (SwiftPM: File → Packages → Update to Latest Package Versions; CocoaPods: change the
tag and run `pod update Werci WerciCrash`).

## 2. Configure each build

Werci gives every project a **DSN** (`https://werci_pub_<key>@<ingest host>/<project id>`), on the project's settings
page of the dashboard. Use one project for internal and TestFlight builds (`staging`) and one for the App Store
(`production`). A DSN can only send data and ships inside the app, but keep it out of chats and issues.

Set the DSN, environment and build ID per build configuration, so switching needs no code change.

**`.xcconfig`** of each configuration:

```
// "//" starts a comment in an xcconfig, so write "https:/$()/" for "https://"
WERCI_DSN = https:/$()/werci_pub_<key>@<ingest host>/<project id>
WERCI_ENVIRONMENT = staging        // Release: production
```

**Info.plist:**

```xml
<key>WerciDSN</key>          <string>$(WERCI_DSN)</string>
<key>WerciEnvironment</key>  <string>$(WERCI_ENVIRONMENT)</string>
<key>WerciBuildId</key>      <string>$(WERCI_BUILD_ID)</string>
```

**Build ID** (which build a crash came from): in CI pass `xcodebuild … WERCI_BUILD_ID=<short git sha>-<build number>`
(fastlane: `xcargs: "WERCI_BUILD_ID=…"`). To give every build an ID, developer builds included, add a **Run Script**
build phase to the app target:

```sh
"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/werci-ios/tools/build-id/werci-build-id.sh"   # Swift Package
"${PODS_ROOT}/Werci/tools/build-id/werci-build-id.sh"                                           # CocoaPods
```

with the Output File `$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/WerciBuildId.txt`, and "Based on
dependency analysis" unticked. It writes `WERCI_BUILD_ID` when set, otherwise a new UUID on every build. It works with
User Script Sandboxing.

The app version comes from `CFBundleShortVersionString` and the service name from the bundle ID: nothing to set.

## 3. Start the SDK

Call `Werci.start` as early as possible in `application(_:didFinishLaunchingWithOptions:)`. It takes about 5 ms on
the main thread and does the rest in the background.

```swift
import Werci
import WerciCrash

func application(_ application: UIApplication,
                 didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    // With Firebase Crashlytics, call FirebaseApp.configure() BEFORE Werci.start
    let info = Bundle.main.infoDictionary ?? [:]
    if let dsn = info["WerciDSN"] as? String, !dsn.isEmpty {
        var options = WerciOptions(dsn: dsn,
                                   environment: info["WerciEnvironment"] as? String ?? "production",
                                   crashReporter: WerciKSCrash())      // leave out without WerciCrash
        options.ignoredHTTPHosts = ["analytics.example.com"]          // see section 6
        options.sensitiveKeys = ["keyword"]                           // see section 6
        #if DEBUG
        options.debugLogging = true
        #endif
        Werci.start(options)
    }
    Werci.setUser(id: restoredAccountId)   // your internal account ID, nil when signed out
    return true
}
```

- A malformed DSN leaves the SDK off; the app is not affected (the reason is in the debug log).
- Every `Werci.*` function can be called from any thread and never throws or crashes the app. Calls before `start` are
  ignored, except `setUser`.

## 4. Users

```swift
Werci.setUser(id: account.id)   // after sign-in, and at launch when the session is restored
Werci.setUser(id: nil)          // after sign-out
```

Use a stable **internal account ID**, never an e-mail address, phone number or national ID number. Werci hashes it
before storage, so the dashboard counts affected users without keeping the real ID.

## 5. Screens and taps

**UIKit** screens are recorded on their own, named after the view controller class (`ProductDetailViewController`);
container controllers are skipped. Taps on buttons and every `UIControl`, table rows, collection cells and views with a
tap or long-press gesture recognizer are recorded too. Give important controls an `accessibilityIdentifier`, otherwise
the dashboard only shows `UIButton`; the SDK never records the text on a button.

```swift
buyButton.accessibilityIdentifier = "buy_button"
```

**SwiftUI** screens and buttons are not visible to the SDK, so report them. Call `trackAction` on the **first line** of
the action, so the requests it starts are attached to the tap:

```swift
ProductDetailView()
    .onAppear { Werci.setScreen("ProductDetail", id: "YourApp.ProductDetailView") }

Button("Buy now") {
    Werci.trackAction("buy_button")
    viewModel.buy()
}
```

Screen and action names are **fixed names**: never a product title or a person's name.

## 6. HTTP requests

Every `URLSession` request (Alamofire included) is recorded: method, path, status code, duration and error. The SDK
reads requests and does not change them, except to add a `traceparent` header for the hosts in
`options.traceparentHosts`.

- Query values of keys such as `token`, `password`, `secret`, `otp` and URL signatures become `REDACTED`; e-mail
  addresses, phone numbers and ID numbers in values are masked; the fragment is dropped.
- List in `options.sensitiveKeys` every query key that carries what the user typed (`["keyword", "full_name"]`). The
  list applies to your own attributes too.
- Path segments that look like IDs become `{id}` (`/api/orders/12345` → `/api/orders/{id}`). For other ID shapes:

  ```swift
  options.routeTemplate = { url in
      url.path.replacingOccurrences(of: #"/INV-\d+"#, with: "/{invoice}", options: .regularExpression)
  }
  ```

- Skip the hosts of ad, analytics and other crash SDKs with `options.ignoredHTTPHosts` (exact host names).

## 7. Errors, logs, events and metrics

```swift
// Handled errors: sent right away, with the latest breadcrumbs
do { try checkout.pay(order) }
catch { Werci.captureException(error, handled: true, ["payment_method": "card"]) }

// Logs: .info and above (.debug is dropped), sent in batches
Werci.log(.info, "Opened order list")
Werci.log(.warn, "Slow payment", ["payment_method": "card"])

// Events (replaces SentrySDK.capture(event:)): the name is a fixed name, details go in params
Werci.captureEvent("payment.failed", level: .warn, params: ["retry": 2], tags: ["gateway": "acme-pay"])

// Breadcrumbs: the steps that led to an error, sent with errors, crashes and hangs
Werci.addBreadcrumb("Checkout started")
Werci.breadcrumb("checkout", "Checkout started", data: ["gateway": "acme-pay"])

// Metrics: sent every 60 seconds and when the app goes to the background
Werci.count("orders.placed", unit: "{order}", ["payment_method": "card"])
Werci.gauge("cart.items", Double(cart.count), unit: "{item}")
Werci.distribution("checkout.duration", elapsedMs, unit: "ms")
```

- `handled: false` is for errors the app could not deal with (a blank screen, a flow that stopped).
- Errors are grouped into issues by type and message, with numbers and UUIDs ignored: keep data that changes per user
  out of the message and put it in attributes.
- Attributes take any key (`payment_method` or `app.shop.payment_method`), up to 64 per record, values up to 1024
  characters. Metric attributes take a few fixed values only, never IDs or user content.

## 8. Crashes and hangs

- With `WerciCrash`, a crash is written when it happens and sent on the next launch, with the crash time and the
  session, user, screen, version and build of the run that crashed.
- Out-of-memory kills in the foreground count as crashes. Watchdog kills of a hung app are sent as hangs.
- A main-thread hang of 2 seconds or more is reported within the session with its stack (needs `WerciCrash`). Change
  the threshold with `options.hangThresholdMs` (0 turns it off).
- **Firebase Crashlytics:** works alongside it; call `FirebaseApp.configure()` before `Werci.start`.
- If your app has another signal-based crash reporter, keep only one of them: only one can own the Mach exception port.

## 9. Upload dSYMs

Stacks are sent as addresses. The dashboard turns them into function names, files and lines with the dSYMs of **the
exact build** you ship, matched by binary UUID. Upload them from CI, right after the archive step:

1. Build release configurations with `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym` (the default for Release).
2. Create an **upload token** (`werci_upl_…`) on the dashboard (Project settings → Upload tokens) and store it as a
   masked CI secret, never in the app or the repo.
3. Download `upload-dsyms.sh` from your Werci dashboard into your repo, then run it on the archive's dSYMs:

   ```bash
   WERCI_API=<your Werci API URL> WERCI_UPLOAD_TOKEN="$WERCI_UPLOAD_TOKEN" \
     ./scripts/upload-dsyms.sh build/YourApp.xcarchive/dSYMs
   ```

The archive holds your app's dSYM (it also covers `WerciCrash`), `Werci.framework.dSYM` (shipped in the XCFramework)
and, with `use_frameworks!`, KSCrash's. Upload them all. For TestFlight and App Store builds, upload the dSYMs of the
archive you sent to App Store Connect.

## 10. Privacy

- `Werci.framework` ships a privacy manifest (`PrivacyInfo.xcprivacy`) with no tracking. It declares User ID, Crash
  Data, Performance Data, Other Diagnostic Data and Device ID (an ID of the app installation, not the IDFA), linked to
  the user, for App Functionality. Declare the same in App Privacy on App Store Connect.
- The SDK never records on-screen text, input fields, request bodies or headers.
- Before writing to disk, it masks strings that look like ID numbers, phone numbers, e-mail addresses, JWTs and bearer
  tokens, and drops attributes named like `password`, `token`, `secret`, `cookie`, `otp`. Still, never log personal
  data on purpose.
- Data waiting to be sent is encrypted on disk (AES-GCM, key in the Keychain), excluded from backups and capped at 5 MB.

## 11. Check the integration

1. Run a Debug build with `options.debugLogging = true`.
2. Watch the SDK's log in Console.app (subsystem `vn.werci.sdk`), or:

   ```bash
   xcrun simctl spawn booted log stream --level debug --predicate 'subsystem == "vn.werci.sdk"'
   ```

   `upload N records → HTTP 200` means the data arrived. `HTTP 401` / `403`: the DSN is wrong or its key was rotated.
3. On the dashboard (environment filter `staging`), check Sessions, Network, Traces, App start and Issues. For Issues,
   call `Werci.captureException` once and trigger a test crash in a Debug build; the crash shows after the app is
   opened again.

**Before the App Store release:** the Release configuration uses the production DSN and `production` environment, CI
uploads every dSYM of the archive, `debugLogging` is on in Debug only, `setUser` is called on sign-in, at launch and on
sign-out, and App Privacy is declared.

When reporting a problem, send the Werci team the debug log excerpt (with the DSN masked), the iOS version and the SDK
version (`WerciSDKInfo.version`).
