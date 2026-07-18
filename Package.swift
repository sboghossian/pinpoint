// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Pinpoint",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Pinpoint",
            path: "Sources/Pinpoint",
            swiftSettings: [
                // Scaffold: stay in Swift 5 language mode so AppKit + Carbon C-callbacks
                // don't drown in Swift 6 strict-concurrency diagnostics.
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
