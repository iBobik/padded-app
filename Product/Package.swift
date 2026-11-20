// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PaddedProduct",
    platforms: [.macOS(.v14)],
    products: [.library(name: "ProductCore", targets: ["ProductCore"]), .library(name: "ProductDemo", targets: ["ProductDemo"])],
    targets: [
        .target(name: "ProductCore"),
        .target(name: "ProductDemo", dependencies: ["ProductCore"]),
        .testTarget(name: "ProductCoreTests", dependencies: ["ProductCore", "ProductDemo"])
    ]
)
