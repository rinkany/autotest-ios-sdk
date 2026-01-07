// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "AutoTestSDK",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        .library(
            name: "AutoTestSDK",
            targets: ["AutoTestSDK"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/daltoniam/Starscream.git", from: "4.0.0")
    ],
    targets: [
        .target(
            name: "AutoTestSDK",
            dependencies: ["Starscream"],
            path: "Sources/AutoTestSDK"
        )
    ]
)
