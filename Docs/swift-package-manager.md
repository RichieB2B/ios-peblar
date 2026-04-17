# Swift Package Manager

Use Swift Package Manager dependencies from `PeblarControl.xcodeproj`.

## Resolve dependencies

Run this before a clean CI build (or when pins change):

```bash
xcodebuild -resolvePackageDependencies -scheme PeblarControl
```

This project commits the lockfile at:

- `PeblarControl.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`

Keep that file in source control so all machines resolve the same versions.

## Local package

The repo also defines a local package in `Package.swift`:

- product: `PeblarCore`
- product: `PeblarModels`
- product: `PeblarNetworking`
- source path: `Sources/PeblarCore/`

`PeblarCore`, `PeblarModels`, and `PeblarNetworking` are linked to
`PeblarControl`, `PeblarWidgets`, and `PeblarControlTests`.

Current incremental migration:

- `PeblarError` lives in `PeblarCore`
- model files are grouped under `PeblarModels` target path (`PeblarControl/Models`)
- networking files are grouped under `PeblarNetworking` target path (`PeblarControl/Networking`)
- keychain remains in app target for now; networking uses injected password providers

## Simulator runtime vs. SDK mismatch

If builds or asset compilation fail with:

`No simulator runtime version from […] available to use with iphonesimulator SDK version …`

the **iOS Simulator platform** for your **currently selected Xcode** is missing or out of date. Install it once:

```bash
./scripts/download-ios-simulator-platform.sh
```

Or in Xcode: **Settings → Platforms → iOS** (download/get the runtime). Ensure `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` points at the Xcode you intend to use, then retry `xcodebuild` or open the project in that same Xcode.
