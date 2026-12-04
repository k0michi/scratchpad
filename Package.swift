// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Scratchpad",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "Scratchpad"
        ),
        .testTarget(
            name: "ScratchpadTests",
            dependencies: ["Scratchpad"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
