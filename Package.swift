// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClawTalk",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "ClawTalk",
            targets: ["ClawTalk"]),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "ClawTalk",
            dependencies: []),
        .testTarget(
            name: "ClawTalkTests",
            dependencies: ["ClawTalk"]),
    ]
)
