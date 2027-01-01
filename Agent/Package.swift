// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KidGuardAgent",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "KidGuardAgent",
            path: "Sources/KidGuardAgent",
            swiftSettings: [.unsafeFlags(["-parse-as-library"])]
        )
    ]
)
