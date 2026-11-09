// swift-tools-version: 5.9
import PackageDescription

// Independent original model: no remote packages, plugins, or root-package link.
let package = Package(
    name: "ProtocolProof",
    products: [.executable(name: "protocol-proof", targets: ["ProofRunner"])],
    targets: [
        .target(name: "BoundedModel"),
        .executableTarget(name: "ProofRunner", dependencies: ["BoundedModel"]),
        .testTarget(name: "BoundedModelTests", dependencies: ["BoundedModel"],
                    path: "Tests/BoundedModelTests")
    ]
)
