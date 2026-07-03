// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "DockPeek",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "DockPeek",
            path: "Sources/DockPeek",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
