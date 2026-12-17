// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "Vapor-Deployer",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        .package(url: "https://github.com/vapor/vapor.git", from: "4.122.4"),
        .package(url: "https://github.com/vapor/leaf.git", from: "4.4.0"),
        .package(url: "https://github.com/vapor/fluent.git", from: "4.12.0"),
        .package(url: "https://github.com/vapor/fluent-sqlite-driver.git", from: "4.8.0"),
        .package(path: "Vendor/Vapor-Mist"),
        .package(url: "https://github.com/elementary-swift/elementary.git", from: "0.6.0"),
    ],
    targets: [
        .executableTarget(
            name: "deployer",
            dependencies: [
                .product(name: "Vapor", package: "vapor"),
                .product(name: "Leaf", package: "leaf"),
                .product(name: "Fluent", package: "fluent"),
                .product(name: "FluentSQLiteDriver", package: "fluent-sqlite-driver"),
                .product(name: "Mist", package: "Vapor-Mist"),
                .product(name: "Elementary", package: "elementary"),
            ],
        ),
        .testTarget(
            name: "DeployerTests",
            dependencies: [
                "deployer",
                .product(name: "Mist", package: "Vapor-Mist"),
                .product(name: "Vapor", package: "vapor"),
            ]
        )
    ],
    swiftLanguageModes: [
        .v6
    ]
)
