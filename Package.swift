// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "ImperatorEQ",
    // The app supports macOS 27 and later, on Apple silicon only. The Core
    // Audio process tap (AudioHardwareCreateProcessTap) is how it captures what
    // the Mac plays. The SDK stamp that decides which generation of AppKit
    // controls gets drawn is applied by build.sh through -Xlinker
    // -platform_version.
    platforms: [.macOS("27.0")],
    targets: [
        .executableTarget(
            name: "ImperatorEQ",
            path: "Sources/ImperatorEQ",
            // swift-tools-version 6.4 turns on Swift 6 language mode, which this
            // pre-concurrency code does not compile under. That migration is a
            // separate job from the SDK stamp.
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
