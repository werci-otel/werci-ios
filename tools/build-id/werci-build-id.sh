#!/bin/sh
# Werci: writes the build ID (`app.build_id`) of this build into the app bundle, as `WerciBuildId.txt`, where the SDK
# reads it (before the Info.plist key `WerciBuildId`). The iOS counterpart of the Werci Gradle plugin's
# generateBuildId task.
#
# Add it as a "Run Script" build phase of the app target:
#   "${PODS_ROOT}/Werci/tools/build-id/werci-build-id.sh"                                       # CocoaPods (:git / :tag)
#   "${BUILD_DIR%/Build/*}/SourcePackages/checkouts/werci-ios/tools/build-id/werci-build-id.sh"  # Swift Package
# with Output Files: $(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/WerciBuildId.txt
# and "Based on dependency analysis" unticked, so it runs on every build. Works with User Script Sandboxing.
#
# The ID is the build setting WERCI_BUILD_ID when it is set (CI: `xcodebuild … WERCI_BUILD_ID=<git sha>-<build>`),
# else a new UUID on every build, as on Android. Stacks are symbolicated by binary UUID, not by this value: it only
# tells the dashboard which build a crash came from.
set -eu

dir="${TARGET_BUILD_DIR:?run this from an Xcode build phase}/${UNLOCALIZED_RESOURCES_FOLDER_PATH:?run this from an Xcode build phase}"
id="${WERCI_BUILD_ID:-}"
if [ -z "$id" ]; then
  id="$(uuidgen | tr '[:upper:]' '[:lower:]')"
fi
mkdir -p "$dir"
printf '%s' "$id" > "$dir/WerciBuildId.txt"
echo "werci-build-id: $id"
