// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Plainly",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Plainly", targets: ["Plainly"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.3.0")
    ],
    targets: [
        .executableTarget(
            name: "Plainly",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown")
            ],
            path: "Sources/Plainly"
        ),
        .testTarget(
            name: "PlainlyTests",
            dependencies: ["Plainly"],
            path: "Tests/PlainlyTests"
        )
    ]
)
