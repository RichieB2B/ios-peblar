// swift-tools-version: 5.10
#if canImport(PackageDescription)
import PackageDescription

let package = Package(
    name: "PeblarCore",
    platforms: [
        .iOS(.v17),
    ],
    products: [
        .library(
            name: "PeblarCore",
            targets: ["PeblarCore"]
        ),
    ],
    targets: [
        .target(
            name: "PeblarCore"
        ),
    ]
)
#endif
