// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FinFlow",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "FinFlow",
            targets: ["FinFlow"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "FinFlow",
            dependencies: [],
            path: "FinFlow"
        )
    ]
)
