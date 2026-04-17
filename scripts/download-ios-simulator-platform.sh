#!/usr/bin/env bash
# Install the iOS Simulator *platform* for the Xcode selected by `xcode-select`.
# Fixes errors like:
#   No simulator runtime version from ["…"] available to use with iphonesimulator SDK version …
# Requires network; may take several minutes the first time.
set -euo pipefail

echo "Developer dir: $(xcode-select -p)"
echo "Xcode:"
xcodebuild -version | head -2
echo ""
echo "Downloading iOS platform (simulator runtimes) for this Xcode…"
xcodebuild -downloadPlatform iOS

echo ""
echo "Simulator runtimes now registered:"
xcrun simctl list runtimes 2>/dev/null || true
