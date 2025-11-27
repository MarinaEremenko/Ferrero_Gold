// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "FerreroServer",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        // 💧 Vapor
        .package(url: "https://github.com/vapor/vapor.git", from: "4.115.0"),
        // 🖼 SwiftGD для постобработки картинок
        .package(url: "https://github.com/twostraws/SwiftGD", from: "2.4.0"),
    ],
    targets: [
        .executableTarget(
            name: "FerreroServer",
            dependencies: [
                .product(name: "Vapor", package: "vapor"),
                .product(name: "SwiftGD", package: "SwiftGD"),
            ],
            swiftSettings: swiftSettings
        )
    ]
)

var swiftSettings: [SwiftSetting] { [
    .enableUpcomingFeature("ExistentialAny"),
] }
