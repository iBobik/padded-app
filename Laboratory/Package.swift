// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PaddedLaboratory",
    platforms: [.macOS(.v13)],
    products: [.library(name: "LabContracts", targets: ["LabContracts"])],
    targets: [
        .target(name: "LabContracts"),
        .testTarget(name: "LabContractsTests", dependencies: ["LabContracts"])
    ]
)
