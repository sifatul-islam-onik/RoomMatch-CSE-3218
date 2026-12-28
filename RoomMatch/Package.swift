// swift-tools-version: 6.0
import PackageDescription

// Only for tests: builds the app's Firebase-free logic so it can be checked with
// `swift test`, without a simulator. The app itself is built from RoomMatch.xcodeproj.
let package = Package(
    name: "RoomMatchCore",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "RoomMatchCore",
            path: "RoomMatch",
            exclude: [
                "Assets.xcassets",
                "Extensions",
                "GoogleService-Info.plist",
                "Info.plist",
                "RoomMatchApp.swift",
                "ViewModels",
                "Views"
            ],
            sources: ["Models", "Services/MatchingService.swift"]
        ),
        .testTarget(
            name: "RoomMatchCoreTests",
            dependencies: ["RoomMatchCore"],
            path: "Tests"
        )
    ],
    swiftLanguageModes: [.v5]
)
