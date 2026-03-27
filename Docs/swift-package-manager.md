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
