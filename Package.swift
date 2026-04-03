// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ClipboardPanel",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "ClipboardPanelKit",
            targets: ["ClipboardPanelKit"]
        ),
        .executable(
            name: "ClipboardPanel",
            targets: ["ClipboardPanel"]
        )
    ],
    targets: [
        .target(
            name: "ClipboardPanelKit",
            path: "Sources/ClipboardPanelKit",
            exclude: ["Resources"]
        ),
        .executableTarget(
            name: "ClipboardPanel",
            dependencies: ["ClipboardPanelKit"],
            path: "Sources/ClipboardPanel"
        ),
        .testTarget(
            name: "ClipboardPanelTests",
            dependencies: ["ClipboardPanelKit"],
            path: "Tests/ClipboardPanelTests"
        )
    ]
)
