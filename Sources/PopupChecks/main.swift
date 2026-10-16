import AppKit
import Carbon
import PopupUI
import TerminalCore

// Native integration checks run in a GUI login session, without input synthesis.
@MainActor func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else { fputs("FAIL: \(message)\n", stderr); exit(1) }
    print("PASS: \(message)")
}

// Exercise this app's Carbon handler directly; no physical keystrokes are synthesized.
@MainActor func deliverHotKeyEvent() throws {
    var event: EventRef?
    let created = CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed),
                              GetCurrentEventTime(), EventAttributes(kEventAttributeUserEvent), &event)
    guard created == noErr, let event else { throw ShortcutError.registration(created) }
    defer { ReleaseEvent(event) }
    var identifier = EventHotKeyID(signature: 0x4D425450, id: 1)
    let parameter = SetEventParameter(event, EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &identifier)
    guard parameter == noErr else { throw ShortcutError.registration(parameter) }
    let sent = SendEventToEventTarget(event, GetApplicationEventTarget())
    guard sent == noErr else { throw ShortcutError.registration(sent) }
}

@MainActor func runChecks() async throws {
    let app = NSApplication.shared
    let suite = "MenuBarTerminal.PopupChecks.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    let controller = AppController(defaults: defaults)
    controller.start()
    // A user may activate the popup before the system has laid out its status item.
    let firstOpenStarted = ContinuousClock.now
    controller.togglePopup()
    try await Task.sleep(for: .milliseconds(300))
    check(controller.popover.isShown, "Immediate first activation opens the popup without a second click")
    print("First activation verified after \(firstOpenStarted.duration(to: .now))")
    controller.closePopup(restoringFocus: true)
    try await Task.sleep(for: .milliseconds(100))
    check(app.activationPolicy() == .accessory, "Accessory activation policy")
    check(controller.statusItem?.button != nil, "Menu bar status item")
    check(controller.popover.behavior == .transient, "Outside-dismissal popover behavior")
    // Use a less common binding so a running development build does not occupy the test binding.
    let custom = Shortcut(keyCode: 40, modifiers: Shortcut.control | Shortcut.option | Shortcut.command, keyLabel: "K")
    controller.changeShortcut(custom)
    check(controller.shortcuts.current == custom && controller.shortcuts.isRegistered, "Native shortcut registration")
    let competing = HotKeyRegistrar()
    let occupied = Shortcut(keyCode: 46, modifiers: Shortcut.control | Shortcut.option | Shortcut.command, keyLabel: "M")
    try competing.replace(with: occupied)
    controller.changeShortcut(occupied)
    check(controller.content.visibleError != nil, "Native conflict produces a visible error")
    check(controller.shortcuts.current == custom, "Conflict preserves prior shortcut")
    competing.unregister()
    controller.changeShortcut(custom)
    check(controller.content.visibleError == nil, "Successful registration clears error")
    try deliverHotKeyEvent()
    try await Task.sleep(for: .milliseconds(250))
    check(controller.popover.isShown, "Carbon hotkey handler opens the popup")
    try deliverHotKeyEvent()
    try await Task.sleep(for: .milliseconds(250))
    check(!controller.popover.isShown, "Carbon hotkey handler toggles the popup closed")
    for _ in 0..<5 {
        controller.statusItem?.button?.performClick(nil)
        try await Task.sleep(for: .milliseconds(250))
        if !controller.popover.isShown {
            print("Diagnostic: running=\(app.isRunning), active=\(app.isActive), status frame=\(String(describing: controller.statusItem?.button?.window?.frame)), popover window=\(String(describing: controller.content.view.window))")
        }
        check(controller.popover.isShown, "Popup opens")
        check(controller.content.view.window?.isKeyWindow == true, "Popup takes keyboard focus")
        check(controller.content.view.window?.firstResponder is NSButton, "Initial accessible control receives focus")
        controller.closePopup(restoringFocus: true)
        try await Task.sleep(for: .milliseconds(250))
        check(!controller.popover.isShown, "Popup closes")
    }
    controller.showPopup()
    try await Task.sleep(for: .milliseconds(250))
    check(controller.popover.isShown, "Popup opens before deactivation")
    app.deactivate()
    try await Task.sleep(for: .milliseconds(250))
    check(!controller.popover.isShown, "Outside-app deactivation dismisses the transient popup")
    check(app.windows.filter { $0.isVisible && $0.canBecomeMain }.isEmpty, "No visible ordinary app window")
    // Re-establish the launch-time foreground app as the focus-return fixture.
    originalFocus?.activate(options: [])
    try await Task.sleep(for: .milliseconds(300))
    let previousPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
    check(previousPID != nil && previousPID != ProcessInfo.processInfo.processIdentifier, "Another app owns focus after deactivation")
    controller.showPopup()
    try await Task.sleep(for: .milliseconds(250))
    check(controller.popover.isShown, "Popup reopens from another app")
    controller.closePopup(restoringFocus: true)
    try await Task.sleep(for: .milliseconds(250))
    check(NSWorkspace.shared.frontmostApplication?.processIdentifier == previousPID, "Explicit close restores the previous app's focus")
    controller.stop()
    defaults.synchronize()
    let reader = Process()
    reader.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    reader.arguments = ["--read-preference", suite]
    try reader.run()
    reader.waitUntilExit()
    check(reader.terminationStatus == 0, "Saved shortcut survives a separate-process read")
    let relaunched = AppController(defaults: UserDefaults(suiteName: suite)!)
    relaunched.start()
    check(relaunched.shortcuts.current == custom && relaunched.shortcuts.isRegistered, "Saved shortcut registers after controller restart")
    relaunched.togglePopup()
    relaunched.togglePopup()
    try await Task.sleep(for: .milliseconds(300))
    check(relaunched.popover.isShown, "Repeated startup input does not cancel the pending opening")
    relaunched.stop()
    let cancelled = AppController(defaults: defaults)
    cancelled.start()
    cancelled.showPopup()
    cancelled.stop()
    try await Task.sleep(for: .milliseconds(300))
    check(!cancelled.popover.isShown && cancelled.statusItem == nil, "Shutdown cancels a pending presentation")
    defaults.removePersistentDomain(forName: suite)
    print("PASS: Native popup integration checks complete")
}

@MainActor final class CheckDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            do { try await runChecks(); exit(0) }
            catch { print("FAIL: \(error)"); exit(1) }
        }
    }
}

if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--read-preference" {
    let defaults = UserDefaults(suiteName: CommandLine.arguments[2])!
    let expected = Shortcut(keyCode: 40, modifiers: Shortcut.control | Shortcut.option | Shortcut.command, keyLabel: "K")
    check(ShortcutPreferences(defaults: defaults).saved == expected, "Separate process reads saved shortcut")
    exit(0)
}

let originalFocus = NSWorkspace.shared.frontmostApplication
let app = NSApplication.shared
let delegate = CheckDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
