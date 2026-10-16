import AppKit
import Carbon
import CoreGraphics
import PopupUI
import TerminalCore

// Native integration checks run in a GUI login session, using local test events.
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
    check(controller.popover.behavior == .applicationDefined, "Only explicit outside clicks and shortcut dismiss the popup")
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
        check(controller.content.view.window?.firstResponder === controller.terminal.terminalView, "Terminal receives initial focus")
        controller.closePopup(restoringFocus: true)
        try await Task.sleep(for: .milliseconds(250))
        check(!controller.popover.isShown, "Popup closes")
    }
    controller.showPopup()
    try await Task.sleep(for: .milliseconds(250))
    check(controller.popover.isShown, "Popup opens before deactivation")
    app.deactivate()
    try await Task.sleep(for: .milliseconds(100))
    check(controller.popover.isShown, "Deactivation alone does not dismiss the popup")
    controller.closePopup(restoringFocus: false)
    try await Task.sleep(for: .milliseconds(100))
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
    try await checkQuitCancellation(controller)
    try await checkTerminal(controller)
    try await checkQuitApproval(defaults)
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

@MainActor func awaitCondition(_ message: String, _ predicate: () -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(10)
    while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(25)) }
    check(predicate(), message)
}

@MainActor func descendants(_ view: NSView) -> [NSView] {
    [view] + view.subviews.flatMap { descendants($0) }
}

@MainActor func escapeEvent(window: NSWindow?) -> NSEvent {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                     windowNumber: window?.windowNumber ?? 0, context: nil, characters: "\u{1b}",
                     charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53)!
}

@MainActor func checkPaste(_ controller: AppController, bracketed: Bool, useMenu: Bool = false) async throws {
    let terminal = controller.terminal
    let token = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12))
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("paste-check-\(token)")
    defer { try? FileManager.default.removeItem(at: file) }
    let text = "héllo 🌍\nsecond line"
    let expected = Data(((bracketed ? "\u{1b}[200~" : "") + text + (bracketed ? "\u{1b}[201~" : "")).utf8)
    let mode = bracketed ? "h" : "l"
    terminal.send("/bin/sh -c 'stty raw -echo; printf \"\\033[?2004\(mode)\"; printf PASTE_READY_%s \(token); /bin/dd bs=1 count=\(expected.count) of=\"\(file.path)\" 2>/dev/null; printf \"\\033[?2004l\"; stty sane; printf PASTE_DONE_%s \(token)'\n")
    try await awaitCondition("Foreground program is ready for clipboard paste") { terminal.displayText.contains("PASTE_READY_\(token)") }
    let clipboard = NSPasteboard.general
    let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
        windowNumber: terminal.terminalView.window!.windowNumber, context: nil,
        characters: "v", charactersIgnoringModifiers: "v", isARepeat: false, keyCode: 9)!
    if !bracketed {
        clipboard.clearContents()
        check(NSApp.mainMenu?.performKeyEquivalent(with: event) == true, "Empty clipboard paste is handled")
        clipboard.setData(Data([0, 1, 2]), forType: .png)
        check(NSApp.mainMenu?.performKeyEquivalent(with: event) == true, "Non-text clipboard paste is handled")
    }
    clipboard.clearContents()
    clipboard.setString(text, forType: .string)
    if useMenu {
        let paste = NSApp.mainMenu?.items.first { $0.submenu?.title == "Edit" }?.submenu?.items.first { $0.title == "Paste" }
        check(paste != nil, "Edit menu exposes Paste")
        check(NSApp.sendAction(paste!.action!, to: paste!.target, from: paste), "Edit > Paste reaches the focused terminal")
    } else {
        check(NSApp.mainMenu?.performKeyEquivalent(with: event) == true, "Command–V dispatches through the native menu")
    }
    try await awaitCondition("Clipboard bytes reach the PTY with correct Unicode, newlines, and paste framing") {
        (try? Data(contentsOf: file)) == expected
    }
    try await awaitCondition("Paste fixture completes") { terminal.displayText.contains("PASTE_DONE_\(token)") }
    check(controller.popover.isShown && controller.content.view.window?.firstResponder === terminal.terminalView,
          "Pasting preserves popup visibility and terminal focus")
}

@MainActor final class QuitAlertProbe {
    var visible = false
    var timer: Timer?
    let deadline = Date().addingTimeInterval(3)
}

@MainActor func checkQuitCancellation(_ controller: AppController) async throws {
    controller.showPopup()
    controller.terminal.send("\n")
    try await awaitCondition("Integrated shell reaches idle") { controller.terminal.session.activity == .idle }
    let session = controller.terminal.session
    let identity = session.identity
    controller.terminal.send("read quit_check_answer\n")
    try await awaitCondition("Input-waiting work is classified running") { session.currentCommand == "read quit_check_answer" }
    controller.closePopup(restoringFocus: false)
    check(session.pid > 0 && session.activity == .running, "Hiding input-waiting work preserves the session")
    var confirmations = 0
    controller.confirmQuit = {
        confirmations += 1
        check(controller.applicationShouldTerminate(NSApp) == .terminateCancel, "Repeated quit cannot open competing confirmation")
        return false
    }
    let oldDelegate = NSApp.delegate
    NSApp.delegate = controller
    defer { NSApp.delegate = oldDelegate; controller.confirmQuit = nil }
    let key = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
        timestamp: 0, windowNumber: 0, context: nil, characters: "q", charactersIgnoringModifiers: "q",
        isARepeat: false, keyCode: 12)!
    check(NSApp.mainMenu?.performKeyEquivalent(with: key) == true, "Cmd-Q reaches the native Quit action")
    let appMenu = NSApp.mainMenu!.items[0].submenu!
    let quitItem = appMenu.items.first { $0.keyEquivalent == "q" }!
    _ = NSApp.sendAction(quitItem.action!, to: quitItem.target, from: quitItem)
    let quitButton = descendants(controller.content.view).compactMap { $0 as? NSButton }.first { $0.title == "Quit" }!
    quitButton.performClick(nil)
    check(confirmations == 3, "Cmd-Q, application menu, and popup Quit all request confirmation for hidden work")
    check(session.identity == identity && session.pid > 0 && session.activity == .running,
          "Canceled quit leaves session and input-waiting work intact")
    controller.confirmQuit = nil
    for visiblePopup in [false, true] {
        if visiblePopup {
            controller.showPopup()
            try await awaitCondition("Popup opens before visible-work quit confirmation") { controller.popover.isShown }
        }
        let originalLevel = controller.content.view.window?.level
        let probe = QuitAlertProbe()
        let dismiss = Timer(timeInterval: 0.05, repeats: true) { _ in
            MainActor.assumeIsolated {
                if let window = NSApp.modalWindow, window.isVisible,
                   let content = window.contentView,
                   let cancel = descendants(content).compactMap({ $0 as? NSButton }).first(where: { $0.title == "Cancel" }) {
                    if visiblePopup, let popup = controller.content.view.window {
                        check(window.level.rawValue > popup.level.rawValue, "Quit dialog has a higher level than the terminal popup")
                        // AppKit's orderedWindows omits some popover/modal windows.
                        // Check the compositor's actual on-screen order using only our window IDs.
                        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
                        let numbers = windows.compactMap { $0[kCGWindowNumber as String] as? Int }
                        if let alertIndex = numbers.firstIndex(of: window.windowNumber),
                           let popupIndex = numbers.firstIndex(of: popup.windowNumber) {
                            check(alertIndex < popupIndex, "Quit dialog is ordered in front of the visible terminal popup")
                        } else { check(false, "Both confirmation and terminal popup are on screen") }
                    }
                    probe.visible = true
                    probe.timer?.invalidate()
                    cancel.performClick(nil)
                } else if Date() > probe.deadline {
                    probe.timer?.invalidate()
                    NSApp.abortModal()
                }
            }
        }
        probe.timer = dismiss
        RunLoop.main.add(dismiss, forMode: .modalPanel)
        check(controller.applicationShouldTerminate(NSApp) == .terminateCancel && probe.visible,
              "Production quit dialog is visible and Cancel preserves work")
        dismiss.invalidate()
        if visiblePopup {
            check(controller.popover.isShown && session.identity == identity && controller.content.view.window?.level == originalLevel,
                  "Cancel preserves the open popup, its original level, and session")
        }
    }
    controller.terminal.send("continue\n")
    try await awaitCondition("Canceled work can continue in the original shell") { session.activity == .idle }
}

@MainActor func checkQuitApproval(_ defaults: UserDefaults) async throws {
    let idle = AppController(defaults: defaults)
    idle.start(); idle.terminal.start()
    try await awaitCondition("Idle quit fixture reaches prompt") { idle.terminal.session.activity == .idle }
    idle.confirmQuit = { check(false, "Idle quit must not ask"); return false }
    var idleReplied = false
    idle.terminationReply = { idleReplied = $0 }
    check(idle.applicationShouldTerminate(NSApp) == .terminateLater, "Reliably idle quit proceeds without confirmation")
    try await awaitCondition("Idle quit reaps its shell before completing") { idleReplied }
    idle.stop()
    let running = AppController(defaults: defaults)
    running.start(); running.terminal.start()
    try await awaitCondition("Active quit fixture reaches prompt") { running.terminal.session.activity == .idle }
    running.terminal.send("sleep 30\n")
    try await awaitCondition("Active quit fixture starts command") { running.terminal.session.currentCommand == "sleep 30" }
    running.confirmQuit = { true }
    var activeReplied = false
    running.terminationReply = { activeReplied = $0 }
    check(running.applicationShouldTerminate(NSApp) == .terminateLater, "Approved quit begins orderly shutdown")
    try await awaitCondition("Approved quit reaps the shell without replacement") { activeReplied && running.terminal.session.pid == 0 }
    running.stop()
    let starting = AppController(defaults: defaults)
    starting.start(); starting.terminal.start()
    starting.confirmQuit = { false }
    check(starting.applicationShouldTerminate(NSApp) == .terminateCancel && starting.terminal.session.pid > 0,
          "Starting or unclassified work requires confirmation")
    starting.stop()
}

@MainActor func checkTerminal(_ controller: AppController) async throws {
    controller.showPopup()
    try await awaitCondition("Terminal is attached on opening") { controller.terminal.isAttached }
    let terminal = controller.terminal
    let identity = terminal.session.identity
    let pid = terminal.session.pid
    check(pid > 0, "Opening starts an interactive shell")
    check(!descendants(controller.content.view).contains { ($0 as? NSButton)?.title == "Close" }, "No Close button")
    controller.statusItem?.button?.performClick(nil)
    check(controller.popover.isShown, "Clicking an already-open icon keeps the popup open")
    terminal.send("print TERMINAL_READY_$((9286+1))\n")
    try await awaitCondition("Shell output is rendered") { terminal.displayText.contains("TERMINAL_READY_9287") }
    try await checkPaste(controller, bracketed: false)
    try await checkPaste(controller, bracketed: true, useMenu: true)
    // Send Escape to a foreground program in raw mode; the program reports its byte.
    terminal.send("/bin/sh -c 'stty raw -echo; printf ESCAPE_FIXTURE_READY; /bin/dd bs=1 count=1 2>/dev/null | /usr/bin/od -An -tu1; stty sane'\n")
    try await Task.sleep(for: .milliseconds(600))
    terminal.terminalView.keyDown(with: escapeEvent(window: terminal.terminalView.window))
    try await awaitCondition("Escape reaches the foreground terminal program") { terminal.displayText.contains(" 27") }
    check(controller.popover.isShown, "Escape does not dismiss the popup")
    let recorder = descendants(controller.content.view).compactMap { $0 as? NSButton }.first { $0.title == "Change shortcut…" }!
    recorder.performClick(nil)
    recorder.keyDown(with: escapeEvent(window: recorder.window))
    check(recorder.title == "Change shortcut…" && controller.popover.isShown, "Escape cancels shortcut recording without dismissal")
    check(controller.content.view.window?.firstResponder === terminal.terminalView, "Recording cancellation restores terminal focus")
    terminal.terminalView.selectAll(nil)
    terminal.terminalView.copy(terminal)
    check(NSPasteboard.general.string(forType: .string)?.contains("TERMINAL_READY_9287") == true, "Terminal selection and copy")
    let oldDimensions = terminal.dimensions
    controller.popover.contentSize = NSSize(width: 850, height: 560)
    try await Task.sleep(for: .milliseconds(200))
    check(terminal.dimensions.cols > oldDimensions.cols, "Popup resizing updates terminal columns")
    controller.closePopup(restoringFocus: false)
    try await Task.sleep(for: .milliseconds(100))
    let rendered = terminal.renderedBatches
    check(!terminal.isAttached && terminal.terminalView.window == nil, "Hidden renderer is detached")
    terminal.send("/usr/bin/seq 1 30000; print HIDDEN_COMPLETED_$((8290+1))\n")
    try await awaitCondition("Verbose hidden command completes") { terminal.displayText.contains("HIDDEN_COMPLETED_8291") }
    check(terminal.renderedBatches == rendered, "Hidden output causes no rendering batches")
    check(terminal.displayText.split(separator: "\n").count <= TerminalAdapter.scrollbackLimit + terminal.dimensions.rows + 1, "Display scrollback stays bounded")
    controller.showPopup()
    try await Task.sleep(for: .milliseconds(200))
    check(terminal.session.identity == identity && terminal.session.pid == pid, "Reopening retains the same shell")
    check(terminal.displayText.contains("HIDDEN_COMPLETED_8291"), "Reopening retains hidden output")
    try await checkPaste(controller, bracketed: true)
    terminal.send("exit\n")
    try await awaitCondition("Session-shell exit starts a fresh identity") { terminal.session.identity != identity && terminal.session.pid > 0 }
    check(controller.popover.isShown && terminal.isAttached, "Shell replacement preserves popup visibility")
    check(controller.content.view.window?.firstResponder === terminal.terminalView, "Fresh shell receives focus")
    try await checkPaste(controller, bracketed: true)
    if CommandLine.arguments.contains("--pause-for-visual-check") {
        print("READY: Visual terminal check")
        fflush(stdout)
        try await Task.sleep(for: .seconds(30))
    }
    check(controller.popover.isShown, "Popup stays open until the outside-click fixture")
    let outside = NSPanel(contentRect: NSRect(x: 20, y: 20, width: 80, height: 80),
                          styleMask: .borderless, backing: .buffered, defer: false)
    let outsideClick = NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 10, y: 10),
        modifierFlags: [], timestamp: 0, windowNumber: outside.windowNumber,
        context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    NSApp.postEvent(outsideClick, atStart: false)
    try await awaitCondition("An outside-window click dismisses the popup") { !controller.popover.isShown }
    outside.close()
    let freshIdentity = terminal.session.identity
    controller.stop()
    try await Task.sleep(for: .milliseconds(150))
    check(terminal.session.pid == 0 && terminal.session.identity == freshIdentity, "App shutdown never restarts a shell")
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
