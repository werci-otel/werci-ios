# Werci iOS SDK

Binary distribution of the Werci iOS SDK (XCFrameworks, no source code). iOS 15+, Xcode 26 or later.

| Product | Content |
|---|---|
| `Werci` | The SDK: logs, errors, crashes (NSException, MetricKit), hangs, screens, taps, network, app start |
| `WerciCrash` (optional) | In-process crash reporter backed by [KSCrash](https://github.com/kstenerud/KSCrash), which your package manager adds |

## Swift Package Manager

```swift
.package(url: "https://github.com/werci-otel/werci-ios", from: "0.1.0")
```
Products: `Werci` and, optionally, `WerciCrash`.

## CocoaPods

```ruby
pod 'Werci',      :git => 'https://github.com/werci-otel/werci-ios.git', :tag => '0.1.0'
pod 'WerciCrash', :git => 'https://github.com/werci-otel/werci-ios.git', :tag => '0.1.0'   # optional
```

## Build ID

Add a Run Script build phase to the app target (Output File:
`$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/WerciBuildId.txt`, "Based on dependency analysis" unticked):

```sh
"${PODS_ROOT}/Werci/tools/build-id/werci-build-id.sh"                                        # CocoaPods
"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/werci-ios/tools/build-id/werci-build-id.sh"  # Swift Package
```
