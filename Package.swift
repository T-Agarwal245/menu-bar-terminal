// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MenuBarTerminal",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "MenuBarTerminal", targets: ["MenuBarTerminal"])],
    targets: [
        .target(name: "TerminalCore"),
        .target(name: "PopupUI", dependencies: ["TerminalCore"]),
        .executableTarget(name: "MenuBarTerminal", dependencies: ["PopupUI"]),
        .executableTarget(name: "PopupChecks", dependencies: ["PopupUI", "TerminalCore"]),
        .testTarget(name: "TerminalCoreTests", dependencies: ["TerminalCore"])
    ]
)
