// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PaddedLaboratory",
    platforms: [.macOS(.v13)],
    products: [.library(name: "LabContracts", targets: ["LabContracts"]),
               .library(name: "LabTransactions", targets: ["LabTransactions"])],
    targets: [
        .target(name: "LabContracts"),
        .testTarget(name: "LabContractsTests", dependencies: ["LabContracts"]),
        .target(name: "LabTransactions", dependencies: ["LabContracts"], exclude: ["README.md"]),
        .testTarget(name: "LabTransactionsTests", dependencies: ["LabTransactions", "LabContracts"])
    ]
)
