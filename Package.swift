// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TocToc",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "OnePasswordPrompts", targets: ["OnePasswordPrompts"]),
        .executable(name: "TocToc", targets: ["TocToc"]),
    ],
    dependencies: [
        // Only for the app. The library has no dependencies.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.1")
    ],
    targets: [
        .target(name: "OnePasswordPrompts"),
        .executableTarget(
            name: "TocToc",
            dependencies: ["OnePasswordPrompts", .product(name: "Sparkle", package: "Sparkle")]),
        .testTarget(name: "OnePasswordPromptsTests", dependencies: ["OnePasswordPrompts"]),
        .testTarget(name: "TocTocTests", dependencies: ["TocToc"]),
    ]
)
