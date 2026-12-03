// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "KaixinguoKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "KaixinguoKit", targets: ["KaixinguoKit"])],
    dependencies: [
        .package(url: "https://github.com/xiaobei206/openhongguo.git", exact: "1.0.3")
    ],
    targets: [
        .target(name: "CENC"),
        .target(
            name: "KaixinguoKit",
            dependencies: ["CENC", .product(name: "Openhongguo", package: "openhongguo")]
        ),
        .testTarget(name: "CENCTests", dependencies: ["CENC"]),
        .testTarget(name: "KaixinguoKitTests", dependencies: ["KaixinguoKit"])
    ]
)
