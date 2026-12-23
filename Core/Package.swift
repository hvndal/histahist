// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HistaclockCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "HistaclockCore", targets: ["HistaclockCore"])],
    targets: [
        .target(name: "HistaclockCore"),
        .testTarget(name: "HistaclockCoreTests", dependencies: ["HistaclockCore"]),
    ]
)
