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
    public var onClose: (() -> Void)?
    public var onQuit: (() -> Void)?
    private let recorder = ShortcutRecorder(title: "", target: nil, action: nil)
    private let message = NSTextField(wrappingLabelWithString: "")
    private let shortcutLabel = NSTextField(labelWithString: "")
    private let closeButton = NSButton(title: "Close", target: nil, action: nil)
    public private(set) var visibleError: String?

    public override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 380))
        view.setAccessibilityLabel("Menu Bar Terminal popup")
        let icon = NSImageView(image: NSImage(systemSymbolName: "terminal", accessibilityDescription: "Terminal")!)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 32, weight: .regular)
        icon.contentTintColor = .secondaryLabelColor
        icon.heightAnchor.constraint(equalToConstant: 42).isActive = true
        let title = NSTextField(labelWithString: "Menu Bar Terminal")
        title.font = .systemFont(ofSize: 19, weight: .semibold)
        let subtitle = NSTextField(labelWithString: "Your terminal, a click away.")
        subtitle.textColor = .secondaryLabelColor
        let placeholder = NSTextField(wrappingLabelWithString: "Terminal coming next.\nThis first build sets up the menu bar popup.")
        placeholder.alignment = .center
        placeholder.textColor = .secondaryLabelColor
        placeholder.font = .systemFont(ofSize: 13)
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
        closeButton.bezelStyle = .rounded
        closeButton.target = self
        closeButton.action = #selector(closePopup)
        closeButton.setAccessibilityLabel("Close popup")
        let quitButton = NSButton(title: "Quit", target: self, action: #selector(quitApp))
        quitButton.bezelStyle = .rounded
        quitButton.setAccessibilityLabel("Quit Menu Bar Terminal")
        let footer = NSStackView(views: [closeButton, quitButton])
        footer.spacing = 12
        let stack = NSStackView(views: [icon, title, subtitle, placeholder, shortcutRow, message, footer])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -16),
            message.widthAnchor.constraint(equalTo: stack.widthAnchor),
            placeholder.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        closeButton.nextKeyView = recorder
        recorder.nextKeyView = quitButton
        quitButton.nextKeyView = closeButton
    }

    public func showShortcut(_ shortcut: Shortcut, error: String? = nil) {
        _ = view
        visibleError = error
        shortcutLabel.stringValue = shortcut.display
        message.stringValue = error ?? "Use the icon or shortcut to toggle. Escape closes."
        message.textColor = error == nil ? .secondaryLabelColor : .systemRed
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Shortcut registration error")
    }

    public func focusInitialControl() {
        view.window?.makeFirstResponder(closeButton)
    }

    public func stopRecording() { recorder.endRecording() }
    @objc private func recordShortcut() { recorder.beginRecording() }
    @objc private func closePopup() { onClose?() }
    @objc private func quitApp() { onQuit?() }
    public override func cancelOperation(_ sender: Any?) {
        if recorder.isRecording { recorder.endRecording() } else { onClose?() }
    }
}
