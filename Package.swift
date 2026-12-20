// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "ImperatorEQ",
    // The app requires macOS 27.3, as every Imperator app does, on Apple silicon
    // only. The Core Audio process tap (AudioHardwareCreateProcessTap) is how it
    // captures what the Mac plays. The SDK stamp that decides which generation
    // of AppKit controls gets drawn is applied by the Makefile through -Xlinker
    // -platform_version.
    platforms: [.macOS("27.3")],
    targets: [
        .executableTarget(
            name: "ImperatorEQ",
            path: "Sources/ImperatorEQ",
            // The Xcode 27 template defaults: everything is @MainActor unless it says
            // otherwise, and the compiler rejects data races rather than warning. What
            // runs off the main actor says so: the engine queue, the HAL's IO and
            // listener threads and the icons' drawing are `nonisolated`, and the TCC
            // completion is `@Sendable`.
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("MemberImportVisibility"),
            ]
        )
    ]
)
