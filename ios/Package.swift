// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RadicalStrikeCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "RadicalStrikeCore",
            targets: ["RadicalStrikeCore"]
        )
    ],
    targets: [
        .target(
            name: "RadicalStrikeCore",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "RadicalStrikeCoreTests",
            dependencies: ["RadicalStrikeCore"]
        )
    ]
)
