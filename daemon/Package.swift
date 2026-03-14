// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "cc-watch-daemon",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "cc-watch-daemon",
            path: "Sources"
        ),
    ]
)
