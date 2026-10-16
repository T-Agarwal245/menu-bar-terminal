import Foundation
import XCTest
@testable import TerminalCore

@MainActor private final class TestRegistrar: ShortcutRegistering {
    var occupied = false
    var registered: Shortcut?
    func replace(with shortcut: Shortcut) throws {
        if occupied { throw ShortcutError.registration(-9878) }
        registered = shortcut
    }
    func unregister() { registered = nil }
}

final class ShortcutTests: XCTestCase {
    @MainActor func testPreferenceSurvivesNewCoordinator() throws {
        let name = "MenuBarTerminal.Tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let custom = Shortcut(keyCode: 40, modifiers: Shortcut.control | Shortcut.command, keyLabel: "K")
        let first = ShortcutCoordinator(registrar: TestRegistrar(), preferences: ShortcutPreferences(defaults: defaults))
        try first.start()
        try first.update(custom)
        let second = ShortcutCoordinator(registrar: TestRegistrar(), preferences: ShortcutPreferences(defaults: defaults))
        XCTAssertEqual(second.current, custom)
        try second.start()
        XCTAssertTrue(second.isRegistered)
    }

    @MainActor func testConflictPreservesWorkingBindingAndPreference() throws {
        let name = "MenuBarTerminal.Tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let registrar = TestRegistrar()
        let preferences = ShortcutPreferences(defaults: defaults)
        let coordinator = ShortcutCoordinator(registrar: registrar, preferences: preferences)
        try coordinator.start()
        registrar.occupied = true
        XCTAssertThrowsError(try coordinator.update(Shortcut(keyCode: 40, modifiers: Shortcut.command, keyLabel: "K")))
        XCTAssertEqual(coordinator.current, .default)
        XCTAssertEqual(registrar.registered, .default)
        XCTAssertNil(preferences.saved)
    }

    @MainActor func testInvalidAndCorruptPreferencesCannotRegisterPlainTyping() throws {
        let name = "MenuBarTerminal.Tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let invalid = Shortcut(keyCode: 40, modifiers: Shortcut.shift, keyLabel: "K")
        defaults.set(try JSONEncoder().encode(invalid), forKey: "popupShortcut.v1")
        let registrar = TestRegistrar()
        let coordinator = ShortcutCoordinator(registrar: registrar, preferences: ShortcutPreferences(defaults: defaults))
        XCTAssertEqual(coordinator.current, .default)
        XCTAssertThrowsError(try coordinator.update(invalid))
        XCTAssertNil(registrar.registered)
    }
}
