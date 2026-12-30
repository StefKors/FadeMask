// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "FadeMask",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .macCatalyst(.v17),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v1)
    ],
    products: [
        .library(name: "FadeMask", targets: ["FadeMask"])
    ],
    targets: [
        .target(name: "FadeMask"),
        .testTarget(name: "FadeMaskTests", dependencies: ["FadeMask"])
    ]
)
