// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RestrictedRFB",
    products: [.library(name: "RestrictedRFB", targets: ["RestrictedRFB"])],
    targets: [
        .target(name: "RestrictedRFB"),
        .testTarget(name: "RestrictedRFBTests", dependencies: ["RestrictedRFB"])
    ]
)
