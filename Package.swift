// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PaddedFoundation",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "DomainCore", targets: ["DomainCore"]),
        .executable(name: "NativeSurfaceProbe", targets: ["NativeSurfaceProbe"]),
    ],
    targets: [
        .target(name: "DomainCore"),
        .executableTarget(name: "NativeSurfaceProbe"),
        .testTarget(name: "DomainCoreTests", dependencies: ["DomainCore"]),
    ]
)
