// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TillTomorrowCore",
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "TillTomorrowCore",
            targets: ["TillTomorrowCore"]
        ),
    ],
    targets: [
        .target(
            name: "TillTomorrowCore"
        ),
        .testTarget(
            name: "TillTomorrowCoreTests",
            dependencies: ["TillTomorrowCore"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
