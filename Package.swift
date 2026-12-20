// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BrueckeCore",
    defaultLocalization: "zh-Hans",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "BrueckeCore",
            targets: ["BrueckeCore"]
        )
    ],
    targets: [
        .target(
            name: "BrueckeCore",
            path: "Sources/BrueckeCore",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "BrueckeCoreTests",
            dependencies: ["BrueckeCore"],
            path: "Tests/BrueckeCoreTests"
        )
    ]
)
