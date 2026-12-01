// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LastClipboard",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "LastClipboard", path: "Sources/LastClipboard")
    ]
)
