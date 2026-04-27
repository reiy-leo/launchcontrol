// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LaunchControl",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "LaunchControl",
            path: "Sources",
            exclude: ["Info.plist", "Resources/AppIcon.iconset"],
            resources: [
                .copy("Resources")
            ]
        )
    ]
)
