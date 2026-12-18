// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MenuBarTerminal",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "MenuBarTerminal", targets: ["MenuBarTerminal"])],
    dependencies: [
        .package(path: "Vendor/SwiftTerm"),
        // Keep in step with SPARKLE_VERSION in .github/workflows/release.yml.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .target(name: "PTYSupport"),
        .systemLibrary(name: "CSQLite"),
        .target(name: "TerminalCore", dependencies: ["PTYSupport", "CSQLite"]),
        .target(name: "PopupUI", dependencies: ["TerminalCore", .product(name: "SwiftTerm", package: "SwiftTerm")]),
        .executableTarget(name: "MenuBarTerminal", dependencies: ["PopupUI", .product(name: "Sparkle", package: "Sparkle")]),
        .executableTarget(name: "PopupChecks", dependencies: ["PopupUI", "TerminalCore"]),
        .testTarget(name: "TerminalCoreTests", dependencies: ["TerminalCore", "PopupUI"])
    ]
)
