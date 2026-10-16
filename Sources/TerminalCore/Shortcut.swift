import Foundation

public struct Shortcut: Codable, Equatable, Sendable {
    // Carbon modifier bits keep persisted shortcuts independent of AppKit event flags.
    public static let command: UInt32 = 256
    public static let shift: UInt32 = 512
    public static let option: UInt32 = 2048
    public static let control: UInt32 = 4096
    public static let `default` = Shortcut(keyCode: 49, modifiers: control | option, keyLabel: "Space")

    public let keyCode: UInt32
    public let modifiers: UInt32
    public let keyLabel: String

    public init(keyCode: UInt32, modifiers: UInt32, keyLabel: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyLabel = keyLabel
    }

    public var isValid: Bool {
        let allowed = Self.command | Self.shift | Self.option | Self.control
        return keyCode < 128 && modifiers & ~allowed == 0
            && modifiers & (Self.command | Self.option | Self.control) != 0
            && !keyLabel.isEmpty && keyLabel.count <= 20
    }

    public var display: String {
        [(Self.control, "⌃"), (Self.option, "⌥"), (Self.shift, "⇧"), (Self.command, "⌘")]
            .filter { modifiers & $0.0 != 0 }.map(\.1).joined() + keyLabel
    }
}

public enum ShortcutError: LocalizedError {
    case invalid
    case registration(Int32)

    public var errorDescription: String? {
        switch self {
        case .invalid: "Include Control, Option, or Command with a key."
        case .registration(let status):
            "This shortcut could not be registered (\(status)). It may be in use by macOS or another app. Choose a different combination."
        }
    }
}

@MainActor public protocol ShortcutRegistering: AnyObject {
    /// A failed replacement must leave the prior registration intact.
    func replace(with shortcut: Shortcut) throws
    func unregister()
}

@MainActor public final class ShortcutPreferences {
    private let defaults: UserDefaults
    private let key = "popupShortcut.v1"

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public var saved: Shortcut? {
        guard let data = defaults.data(forKey: key),
              let value = try? JSONDecoder().decode(Shortcut.self, from: data), value.isValid else { return nil }
        return value
    }

    public func save(_ value: Shortcut) throws {
        guard value.isValid else { throw ShortcutError.invalid }
        defaults.set(try JSONEncoder().encode(value), forKey: key)
    }
}

@MainActor public final class ShortcutCoordinator {
    public private(set) var current: Shortcut
    public private(set) var isRegistered = false
    private let registrar: any ShortcutRegistering
    private let preferences: ShortcutPreferences

    public init(registrar: any ShortcutRegistering, preferences: ShortcutPreferences) {
        self.registrar = registrar
        self.preferences = preferences
        current = preferences.saved ?? .default
    }

    public func start() throws {
        try registrar.replace(with: current)
        isRegistered = true
    }

    public func update(_ value: Shortcut) throws {
        guard value.isValid else { throw ShortcutError.invalid }
        try registrar.replace(with: value)
        // Encoding this fixed-size Codable value cannot fail for valid input.
        try preferences.save(value)
        current = value
        isRegistered = true
    }

    public func stop() {
        registrar.unregister()
        isRegistered = false
    }
}
