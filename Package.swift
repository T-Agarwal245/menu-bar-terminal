// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MenuBarTerminal",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "MenuBarTerminal", targets: ["MenuBarTerminal"])],
    dependencies: [.package(path: "Vendor/SwiftTerm")],
    targets: [
        .target(name: "PTYSupport"),
        .target(name: "TerminalCore", dependencies: ["PTYSupport"]),
        .target(name: "PopupUI", dependencies: ["TerminalCore", .product(name: "SwiftTerm", package: "SwiftTerm")]),
        .executableTarget(name: "MenuBarTerminal", dependencies: ["PopupUI"]),
        .executableTarget(name: "PopupChecks", dependencies: ["PopupUI", "TerminalCore"]),
        .testTarget(name: "TerminalCoreTests", dependencies: ["TerminalCore"])
    ]
)
