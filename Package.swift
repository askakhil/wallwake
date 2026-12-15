// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Wallwake",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Wallwake", targets: ["Wallwake"])
    ],
    targets: [
        .target(name: "WallwakeCore"),
        .executableTarget(
            name: "Wallwake",
            dependencies: ["WallwakeCore"]
        ),
        .testTarget(
            name: "WallwakeCoreTests",
            dependencies: ["WallwakeCore"]
        )
    ]
)
