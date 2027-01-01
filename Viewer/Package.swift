// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KidGuardViewer",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "KidGuardViewer",
            path: "Sources/KidGuardViewer",
            swiftSettings: [.unsafeFlags(["-parse-as-library"])]
        )
    ]
)
