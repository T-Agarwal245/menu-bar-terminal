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
    public var onQuit: (() -> Void)?
    private let recorder = ShortcutRecorder(title: "", target: nil, action: nil)
    private let message = NSTextField(wrappingLabelWithString: "")
    private let activityLabel = NSTextField(labelWithString: "Starting shell integration.")
    private let shortcutLabel = NSTextField(labelWithString: "")
    public var terminal: TerminalAdapter?
    private let terminalContainer = NSView()
    public private(set) var visibleError: String?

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
        let quitButton = NSButton(title: "Quit", target: self, action: #selector(quitApp))
        quitButton.bezelStyle = .rounded
        quitButton.setAccessibilityLabel("Quit Menu Bar Terminal")
        let footer = NSStackView(views: [quitButton])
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
        recorder.nextKeyView = quitButton

    }

    public func showShortcut(_ shortcut: Shortcut, error: String? = nil) {
        _ = view
        visibleError = error
        shortcutLabel.stringValue = shortcut.display
        message.stringValue = error ?? "Click outside or use the shortcut to hide. Escape goes to the terminal."
        message.textColor = error == nil ? .secondaryLabelColor : .systemRed
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Shortcut registration error")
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
    @objc private func quitApp() { onQuit?() }
    public override func cancelOperation(_ sender: Any?) {
        if recorder.isRecording { recorder.endRecording(); focusInitialControl() }
        else { terminal?.send("\u{1b}") }
    }
}
