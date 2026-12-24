// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TocToc",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "OnePasswordPrompts", targets: ["OnePasswordPrompts"]),
        .executable(name: "TocToc", targets: ["TocToc"]),
    ],
    targets: [
        .target(name: "OnePasswordPrompts"),
        .executableTarget(name: "TocToc", dependencies: ["OnePasswordPrompts"]),
        .testTarget(name: "OnePasswordPromptsTests", dependencies: ["OnePasswordPrompts"]),
        .testTarget(name: "TocTocTests", dependencies: ["TocToc"]),
    ]
)
