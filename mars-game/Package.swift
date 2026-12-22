// swift-tools-version:5.9
import PackageDescription

// The rules of the game, testable without a simulator. The app compiles the same files directly.
let package = Package(
    name: "ColonyEngine",
    targets: [
        .target(name: "ColonyEngine", path: "Colony/Engine"),
        .testTarget(name: "EngineTests", dependencies: ["ColonyEngine"], path: "EngineTests"),
    ]
)
