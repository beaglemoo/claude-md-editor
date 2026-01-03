// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClaudeConfigEditor",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "ClaudeConfigEditor",
            path: "ClaudeConfigEditor"
        )
    ]
)
