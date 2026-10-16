import AppKit
import OSLog
import TerminalCore

@MainActor public final class AppController: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    public let popover = NSPopover()
    public let content = PopupViewController()
    public private(set) var statusItem: NSStatusItem?
    public let shortcuts: ShortcutCoordinator
    private let registrar: HotKeyRegistrar
    private let lifecycleLog = Logger(subsystem: "local.menubarterminal.app", category: "Lifecycle")
    private var previousApp: NSRunningApplication?
    private var restoreFocusOnClose = false
    private var didStart = false
    private var pendingShow = false
    private var presentationTask: Task<Void, Never>?

    public init(defaults: UserDefaults = .standard) {
        registrar = HotKeyRegistrar()
        shortcuts = ShortcutCoordinator(registrar: registrar, preferences: ShortcutPreferences(defaults: defaults))
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) { start() }

    public func start() {
        guard !didStart else { return }
        didStart = true
        lifecycleLog.notice("Starting menu bar interface")
        NSApp.setActivationPolicy(.accessory)
        NotificationCenter.default.addObserver(self, selector: #selector(applicationActivated),
            name: NSApplication.didBecomeActiveNotification, object: NSApp)
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        item.button?.image = NSImage(systemSymbolName: "terminal", accessibilityDescription: "Menu Bar Terminal")
        item.button?.image?.isTemplate = true
        item.button?.target = self
        item.button?.action = #selector(togglePopup)
        item.button?.toolTip = "Menu Bar Terminal"
        item.button?.setAccessibilityLabel("Menu Bar Terminal")
        popover.behavior = .transient
        popover.animates = false
        popover.contentSize = NSSize(width: 400, height: 380)
        popover.contentViewController = content
        popover.delegate = self
        content.onClose = { [weak self] in self?.closePopup(restoringFocus: true) }
        content.onQuit = { NSApp.terminate(nil) }
        content.onShortcut = { [weak self] shortcut in self?.changeShortcut(shortcut) }
        registrar.onPress = { [weak self] in self?.togglePopup() }
        do {
            try shortcuts.start()
            content.showShortcut(shortcuts.current)
        } catch {
            // The icon always stays usable when the saved shortcut is occupied.
            content.showShortcut(shortcuts.current, error: error.localizedDescription)
        }
    }

    @objc public func togglePopup() {
        lifecycleLog.notice("Toggle received active=\(NSApp.isActive) shown=\(self.popover.isShown) pending=\(self.pendingShow)")
        // Repeated input while macOS is preparing the anchor must not cancel opening.
        if pendingShow { return }
        if popover.isShown { closePopup(restoringFocus: true) } else { showPopup() }
    }

    public func showPopup() {
        guard !popover.isShown, !pendingShow, statusItem?.button != nil else { return }
        let frontmost = NSWorkspace.shared.frontmostApplication
        previousApp = frontmost?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : frontmost
        restoreFocusOnClose = false
        pendingShow = true
        schedulePresentation()
    }

    @objc private func applicationActivated(_ notification: Notification) {
        lifecycleLog.notice("Application activation notification")
        if pendingShow { schedulePresentation() }
    }

    private func schedulePresentation() {
        guard pendingShow, presentationTask == nil else { return }
        presentationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            // Status items can exist before their system-owned anchor is ready.
            // Retry only this user request, for at most one second; never poll at idle.
            for attempt in 0..<40 {
                if attempt == 0 { logPresentationState("First presentation attempt") }
                guard !Task.isCancelled, pendingShow else { return }
                if presentPopupIfReady() {
                    lifecycleLog.notice("Popup presentation succeeded")
                    pendingShow = false
                    presentationTask = nil
                    return
                }
                do { try await Task.sleep(for: .milliseconds(25)) }
                catch { return }
            }
            logPresentationState("Presentation request timed out")
            // A later click must be able to retry if activation was refused.
            pendingShow = false
            presentationTask = nil
        }
    }

    private func logPresentationState(_ stage: String) {
        let hasWindow = statusItem?.button?.window != nil
        let anchorVisible = statusItem?.button?.window?.isVisible == true
        let hasScreen = statusItem?.button?.window?.screen != nil
        lifecycleLog.notice("\(stage, privacy: .public) active=\(NSApp.isActive) window=\(hasWindow) visible=\(anchorVisible) screen=\(hasScreen)")
    }

    private func presentPopupIfReady() -> Bool {
        guard let button = statusItem?.button,
              let window = button.window, window.isVisible, window.screen != nil else { return false }
        button.layoutSubtreeIfNeeded()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        guard popover.isShown else { return false }
        // An accessory app launched by Launch Services can refuse activation
        // while it has no presented window. Show the popup before requesting focus.
        content.view.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        content.focusInitialControl()
        return true
    }

    private func cancelPresentation() {
        pendingShow = false
        presentationTask?.cancel()
        presentationTask = nil
    }

    public func closePopup(restoringFocus: Bool) {
        cancelPresentation()
        restoreFocusOnClose = restoringFocus
        popover.performClose(nil)
    }

    public func popoverDidClose(_ notification: Notification) {
        content.stopRecording()
        if restoreFocusOnClose { previousApp?.activate(options: []) }
        previousApp = nil
        restoreFocusOnClose = false
    }

    public func changeShortcut(_ shortcut: Shortcut) {
        do {
            try shortcuts.update(shortcut)
            content.showShortcut(shortcuts.current)
        } catch {
            content.showShortcut(shortcuts.current, error: error.localizedDescription)
        }
        content.focusInitialControl()
    }

    public func applicationWillTerminate(_ notification: Notification) { stop() }

    public func stop() {
        shortcuts.stop()
        cancelPresentation()
        NotificationCenter.default.removeObserver(self)
        popover.close()
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
        didStart = false
    }
}
