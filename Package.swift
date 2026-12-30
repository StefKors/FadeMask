// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "FadeMask",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "FadeMask", targets: ["FadeMask"])
    ],
    targets: [
        .target(name: "FadeMask"),
        .testTarget(name: "FadeMaskTests", dependencies: ["FadeMask"])
    ]
)
