// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Markly",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Markly", targets: ["Markly"])
    ],
    targets: [
        .executableTarget(
            name: "Markly",
            path: "Sources/Markly",
            resources: [
                .copy("Resources")
            ],
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        )
    ]
)
