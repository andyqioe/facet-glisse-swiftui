// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "facet-glisse-swiftui",
    platforms: [.iOS(.v18)],
    products: [.library(name: "facet", targets: ["facet"])],
    targets: [
        .target(name: "facet", resources: [.process("resources")]),
        .testTarget(name: "facet_tests", dependencies: ["facet"]),
    ]
)
