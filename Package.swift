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
        .library(
            name: "PeblarModels",
            targets: ["PeblarModels"]
        ),
        .library(
            name: "PeblarNetworking",
            targets: ["PeblarNetworking"]
        ),
    ],
    targets: [
        .target(
            name: "PeblarCore"
        ),
        .target(
            name: "PeblarModels",
            path: "PeblarControl/Models"
        ),
        .target(
            name: "PeblarNetworking",
            dependencies: ["PeblarCore", "PeblarModels"],
            path: "PeblarControl/Networking"
        ),
    ]
)
#endif
