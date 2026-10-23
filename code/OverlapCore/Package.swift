// swift-tools-version: 6.0
// Shared logic for Overlap. Builds and tests on macOS and Windows; see design.md §5.

import PackageDescription

let package = Package(
    name: "OverlapCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "OverlapCore", targets: ["OverlapCore"]),
    ],
    targets: [
        .target(name: "OverlapCore"),
        .testTarget(name: "OverlapCoreTests", dependencies: ["OverlapCore"]),
    ]
)
