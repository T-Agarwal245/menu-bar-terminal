import AppKit
import TerminalCore

@MainActor final class ShortcutRecorder: NSButton {
    var onRecord: ((Shortcut) -> Void)?
    var onCancel: (() -> Void)?
    private(set) var isRecording = false
    private var normalTitle = ""

    override var acceptsFirstResponder: Bool { true }

    func beginRecording() {
        normalTitle = title
        isRecording = true
        title = "Press a shortcut…"
        setAccessibilityLabel("Press a keyboard shortcut, or Escape to cancel")
        window?.makeFirstResponder(self)
    }

    func endRecording() {
        guard isRecording else { return }
        isRecording = false
        title = normalTitle
        setAccessibilityLabel("Change popup keyboard shortcut")
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if isRecording { keyDown(with: event); return true }
        return super.performKeyEquivalent(with: event)
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else { super.keyDown(with: event); return }
        if event.keyCode == 53 { endRecording(); onCancel?(); return }
        var modifiers: UInt32 = 0
        if event.modifierFlags.contains(.command) { modifiers |= Shortcut.command }
        if event.modifierFlags.contains(.option) { modifiers |= Shortcut.option }
        if event.modifierFlags.contains(.control) { modifiers |= Shortcut.control }
        if event.modifierFlags.contains(.shift) { modifiers |= Shortcut.shift }
        let names: [UInt16: String] = [49: "Space", 36: "Return", 48: "Tab", 51: "Delete",
            123: "←", 124: "→", 125: "↓", 126: "↑"]
        let label = names[event.keyCode] ?? event.charactersIgnoringModifiers?.uppercased() ?? "Key \(event.keyCode)"
        let shortcut = Shortcut(keyCode: UInt32(event.keyCode), modifiers: modifiers, keyLabel: label)
        endRecording()
        onRecord?(shortcut)
    }
}

@MainActor public final class PopupViewController: NSViewController {
    public var onShortcut: ((Shortcut) -> Void)?
    public var onNewSession: (() -> Void)?
    private let newSessionButton = NSButton(title: "New session", target: nil, action: nil)
    public var onQuit: (() -> Void)?
    private let quitButton = NSButton(title: "Quit", target: nil, action: nil)
    private let recorder = ShortcutRecorder(title: "", target: nil, action: nil)
    private let message = NSTextField(wrappingLabelWithString: "")
    private let activityLabel = NSTextField(labelWithString: "Starting shell integration.")
    private let shortcutLabel = NSTextField(labelWithString: "")
    public var terminal: TerminalAdapter?
    private let terminalContainer = NSView()
    public private(set) var visibleError: String?
    private var confirmationView: NSView?
    private var confirmationMonitor: Any?
    private var confirmationReply: ((Bool) -> Void)?
    public var isConfirming: Bool { confirmationView != nil }

    public func showConfirmation(title: String, detail: String, action: String, reply: @escaping (Bool) -> Void) {
        _ = view
        guard !isConfirming else { return }
        stopRecording()
        let overlay: NSView
        let menuContent = NSView()
        menuContent.translatesAutoresizingMaskIntoConstraints = false
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = 12
            glass.contentView = menuContent
            overlay = glass
        } else {
            let blur = NSVisualEffectView()
            blur.material = .popover
            blur.blendingMode = .withinWindow
            blur.state = .active
            blur.wantsLayer = true
            blur.layer?.cornerRadius = 12
            blur.layer?.masksToBounds = true
            blur.addSubview(menuContent)
            overlay = blur
        }
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 12
        shadow.shadowOffset = NSSize(width: 0, height: -3)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
        overlay.shadow = shadow
        NSLayoutConstraint.activate([
            menuContent.leadingAnchor.constraint(equalTo: overlay.leadingAnchor),
            menuContent.trailingAnchor.constraint(equalTo: overlay.trailingAnchor),
            menuContent.topAnchor.constraint(equalTo: overlay.topAnchor),
            menuContent.bottomAnchor.constraint(equalTo: overlay.bottomAnchor)
        ])
        overlay.setAccessibilityHelp(detail)
        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.setAccessibilityLabel("Will terminate all tasks")
        let heading = NSTextField(labelWithString: "Will terminate all tasks")
        heading.font = .systemFont(ofSize: 12, weight: .semibold)
        heading.textColor = .labelColor
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelConfirmationAction))
        cancel.isBordered = false
        cancel.focusRingType = .none
        cancel.alignment = .left
        cancel.font = .systemFont(ofSize: 13)
        cancel.keyEquivalent = "\r"
        let approve = NSButton(title: action == "Quit and Stop Work" ? "Quit" : "New session",
                               target: self, action: #selector(approveConfirmation))
        approve.identifier = NSUserInterfaceItemIdentifier("confirmation-approve")
        approve.isBordered = false
        approve.focusRingType = .none
        approve.alignment = .left
        approve.font = .systemFont(ofSize: 13)
        approve.contentTintColor = .systemRed
        let divider = NSBox()
        divider.boxType = .separator
        let stack = NSStackView(views: [heading, divider, cancel, approve])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        menuContent.addSubview(stack)
        view.addSubview(overlay)
        let anchor = action == "Quit and Stop Work" ? quitButton : newSessionButton
        NSLayoutConstraint.activate([
            overlay.widthAnchor.constraint(equalToConstant: ceil(heading.intrinsicContentSize.width) + 24),
            overlay.centerXAnchor.constraint(equalTo: anchor.centerXAnchor),
            overlay.bottomAnchor.constraint(equalTo: anchor.topAnchor, constant: -6),
            stack.leadingAnchor.constraint(equalTo: menuContent.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: menuContent.trailingAnchor, constant: -12),
            stack.topAnchor.constraint(equalTo: menuContent.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: menuContent.bottomAnchor, constant: -10),
            divider.widthAnchor.constraint(equalTo: stack.widthAnchor),
            cancel.widthAnchor.constraint(equalTo: stack.widthAnchor),
            approve.widthAnchor.constraint(equalTo: stack.widthAnchor),
            cancel.heightAnchor.constraint(equalToConstant: 24),
            approve.heightAnchor.constraint(equalToConstant: 24)
        ])
        confirmationView = overlay
        confirmationReply = reply
        confirmationMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, let confirmationView = self.confirmationView else { return }
                let point = confirmationView.convert(event.locationInWindow, from: nil)
                if event.window !== self.view.window || !confirmationView.bounds.contains(point) {
                    self.cancelConfirmation()
                }
            }
            return event
        }
        cancel.nextKeyView = approve
        approve.nextKeyView = cancel
        view.window?.makeFirstResponder(cancel)
    }

    public func cancelConfirmation() { finishConfirmation(false) }
    private func finishConfirmation(_ approved: Bool) {
        guard let overlay = confirmationView else { return }
        let reply = confirmationReply
        if let confirmationMonitor { NSEvent.removeMonitor(confirmationMonitor) }
        confirmationMonitor = nil
        confirmationReply = nil
        confirmationView = nil
        overlay.removeFromSuperview()
        focusInitialControl()
        reply?(approved)
    }
    @objc private func cancelConfirmationAction() { finishConfirmation(false) }
    @objc private func approveConfirmation() { finishConfirmation(true) }


    public override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 500))
        view.setAccessibilityLabel("Menu Bar Terminal popup")
        shortcutLabel.font = .monospacedSystemFont(ofSize: 13, weight: .medium)
        shortcutLabel.setAccessibilityLabel("Current popup shortcut")
        recorder.bezelStyle = .rounded
        recorder.title = "Change shortcut…"
        recorder.target = self
        recorder.action = #selector(recordShortcut)
        recorder.setAccessibilityLabel("Change popup keyboard shortcut")
        recorder.toolTip = "Record a key with Control, Option, or Command. Escape cancels."
        recorder.onRecord = { [weak self] value in self?.onShortcut?(value) }
        recorder.onCancel = { [weak self] in self?.focusInitialControl() }
        let shortcutRow = NSStackView(views: [shortcutLabel, recorder])
        shortcutRow.spacing = 12
        shortcutRow.alignment = .centerY
        message.font = .systemFont(ofSize: 11)
        message.alignment = .center
        message.textColor = .secondaryLabelColor
        message.heightAnchor.constraint(equalToConstant: 48).isActive = true
        quitButton.target = self
        quitButton.action = #selector(quitApp)
        quitButton.bezelStyle = .rounded
        quitButton.setAccessibilityLabel("Quit Menu Bar Terminal")
        newSessionButton.bezelStyle = .rounded
        newSessionButton.target = self
        newSessionButton.action = #selector(newSession)
        newSessionButton.setAccessibilityLabel("New session")
        let footer = NSStackView(views: [newSessionButton, quitButton])
        footer.spacing = 12
        activityLabel.font = .systemFont(ofSize: 11)
        activityLabel.textColor = .secondaryLabelColor
        activityLabel.setAccessibilityLabel("Shell activity")
        let stack = NSStackView(views: [terminalContainer, activityLabel, shortcutRow, message, footer])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            message.widthAnchor.constraint(equalTo: stack.widthAnchor),
            terminalContainer.widthAnchor.constraint(equalTo: stack.widthAnchor),
            terminalContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 280)
        ])
        recorder.nextKeyView = newSessionButton
        newSessionButton.nextKeyView = quitButton

    }

    public func showShortcut(_ shortcut: Shortcut, error: String? = nil) {
        _ = view
        visibleError = error
        shortcutLabel.stringValue = shortcut.display
        message.stringValue = error ?? "Click outside or use the shortcut to hide. Escape goes to the terminal."
        message.textColor = error == nil ? .secondaryLabelColor : .systemRed
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Shortcut registration error")
    }

    public func showReplacementState(_ replacing: Bool) {
        newSessionButton.isEnabled = !replacing
    }

    public func showSessionError(_ error: String?) {
        visibleError = error
        message.stringValue = error.map { $0 + " Choose New session to retry." }
            ?? "Click outside or use the shortcut to hide. Escape goes to the terminal."
        message.textColor = error == nil ? .secondaryLabelColor : .systemRed
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Session launch error")
    }

    public func showActivity(_ text: String) {
        activityLabel.stringValue = text
        activityLabel.toolTip = text
    }

    public func focusInitialControl() {
        terminal?.focus()
    }

    public func attachTerminal() {
        _ = view
        view.layoutSubtreeIfNeeded()
        terminal?.attach(to: terminalContainer)
        terminal?.start()
    }

    public func detachTerminal() { terminal?.detach() }

    public func stopRecording() { recorder.endRecording() }
    @objc private func recordShortcut() { recorder.beginRecording() }
    @objc private func newSession() { onNewSession?() }
    @objc private func quitApp() { onQuit?() }
    public override func cancelOperation(_ sender: Any?) {
        if isConfirming { cancelConfirmation() }
        else if recorder.isRecording { recorder.endRecording(); focusInitialControl() }
        else { terminal?.send("\u{1b}") }
    }
}
