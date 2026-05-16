// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "Appdata",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "Appdata", targets: ["Appdata"])
    ],
    targets: [
        .target(name: "Appdata", path: "Sources/Appdata")
    ]
)
