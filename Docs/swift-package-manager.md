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
