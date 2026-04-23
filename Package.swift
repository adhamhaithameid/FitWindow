// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FitWindow",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "FitWindow", targets: ["FitWindow"]),
    ],
    targets: [
        .target(
            name: "FitWindow",
            path: "Sources/FitWindow"
        ),
        .testTarget(
            name: "FitWindowTests",
            dependencies: ["FitWindow"],
            path: "Tests/FitWindowTests"
        ),
    ]
)
