// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MPocketCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MPocketCore", targets: ["MPocketCore"])
    ],
    targets: [
        .target(name: "MPocketCore"),
        .testTarget(name: "MPocketCoreTests", dependencies: ["MPocketCore"], resources: [.copy("Fixtures")])
    ],
    swiftLanguageModes: [.v5]
)
