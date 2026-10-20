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

@MainActor private final class HistoryStackView: NSStackView {
    override var isFlipped: Bool { true }
}

// History text truncates within the existing popup instead of contributing its
// full command/directory width to the popover's minimum fitting size.
@MainActor private final class HistoryTitleButton: NSButton {
    override var intrinsicContentSize: NSSize {
        NSSize(width: 0, height: super.intrinsicContentSize.height)
    }
}
@MainActor private final class HistoryMetadataField: NSTextField {
    override var intrinsicContentSize: NSSize {
        NSSize(width: 0, height: super.intrinsicContentSize.height)
    }
}

@MainActor public final class PopupViewController: NSViewController, NSMenuDelegate {
    private let starButton = NSButton(checkboxWithTitle: "Star", target: nil, action: nil)
    private let overflowButton = NSPopUpButton(frame: .zero, pullsDown: true)
    private var discardMenuItem: NSMenuItem?
    private var historyStars: [NSButton: UUID] = [:]
    private var historyDeletes: [NSButton: UUID] = [:]
    public var onSessionMenuTracking: ((Bool) -> Void)?
    public private(set) var isTrackingSessionMenu = false
    public var onHistoryStar: ((UUID, Bool) -> Void)?
    public var onDeleteArchive: ((UUID) -> Void)?
    public var onRestoreArchive: ((UUID) -> Void)?
    public var onPurgeArchive: ((UUID) -> Void)?
    public var onPurgeRecentlyDeleted: (() -> Void)?
    public var onDeleteAllArchives: ((Bool) -> Void)?
    private var recoveryRestores: [NSButton: UUID] = [:]
    private var recoveryPurges: [NSButton: UUID] = [:]
    public private(set) var recentlyDeletedItems: [SavedSession] = []
    public private(set) var recoveryExpanded = false
    public private(set) var isBulkDeletionPresented = false
    public private(set) var bulkRecoveryEnabled = false
    public private(set) var isHistoryBusy = false
    private let keepIdleButton = NSButton(checkboxWithTitle: "Keep idle", target: nil, action: nil)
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
    private let historyScroll = NSScrollView()
    private let historyRows = HistoryStackView()
    private let historyButton = NSButton(title: "History", target: nil, action: nil)
    private let reopenButton = NSButton(title: "Reopen last", target: nil, action: nil)
    private let retryButton = NSButton(title: "Retry shell", target: nil, action: nil)
    public var onHistory: (() -> Void)?
    public var onReopenLast: (() -> Void)?
    public var onSelectArchive: ((UUID) -> Void)?
    public private(set) var isShowingHistory = false
    public private(set) var historyItems: [SavedSession] = []
    public private(set) var confirmationDetail: String?
    private var historyButtons: [NSButton: UUID] = [:]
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
        confirmationDetail = detail
        let historySwitch = action == "Open session"
        let newSessionSwitch = action == "Stop Work and Start New Session"
        overlay.setAccessibilityLabel(title)
        let heading = NSTextField(wrappingLabelWithString: historySwitch ? title : "Will terminate all tasks")
        heading.font = .systemFont(ofSize: 12, weight: .semibold)
        heading.textColor = .labelColor
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelConfirmationAction))
        cancel.isBordered = false
        cancel.focusRingType = .none
        cancel.alignment = .left
        cancel.font = .systemFont(ofSize: 13)
        cancel.keyEquivalent = "\r"
        let approve = NSButton(title: historySwitch ? action : (action == "Quit and Stop Work" ? "Quit" : "New session"),
                               target: self, action: #selector(approveConfirmation))
        approve.identifier = NSUserInterfaceItemIdentifier("confirmation-approve")
        approve.isBordered = false
        approve.focusRingType = .none
        approve.alignment = .left
        approve.font = .systemFont(ofSize: 13)
        approve.contentTintColor = .systemRed
        let divider = NSBox()
        divider.boxType = .separator
        let summary = detail.contains("Nothing from this session will be archived")
            ? "Nothing from this session will be archived."
            : "Only previously completed work will be archived."
        let explanation = NSTextField(wrappingLabelWithString: historySwitch ? detail : summary)
        explanation.font = .systemFont(ofSize: 12)
        let stack = NSStackView(views: (historySwitch || newSessionSwitch) ? [heading, explanation, divider, cancel, approve] : [heading, divider, cancel, approve])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        menuContent.addSubview(stack)
        view.addSubview(overlay)
        let anchor = action == "Quit and Stop Work" ? quitButton : newSessionButton
        NSLayoutConstraint.activate([
            overlay.widthAnchor.constraint(equalToConstant: (historySwitch || newSessionSwitch) ? 380 : ceil(heading.intrinsicContentSize.width) + 24),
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
        confirmationDetail = nil
        confirmationView = nil
        overlay.removeFromSuperview()
        focusInitialControl()
        reply?(approved)
    }
    @objc private func cancelConfirmationAction() { finishConfirmation(false) }
    @objc private func approveConfirmation() { finishConfirmation(true) }


    public override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 500))
        // History detaches the terminal, whose intrinsic size otherwise supplies
        // the popup's width. Keep its normal minimum while allowing larger sizes.
        view.widthAnchor.constraint(greaterThanOrEqualToConstant: 760).isActive = true
        view.heightAnchor.constraint(greaterThanOrEqualToConstant: 500).isActive = true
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
        message.heightAnchor.constraint(equalToConstant: 32).isActive = true
        quitButton.target = self
        quitButton.action = #selector(quitApp)
        quitButton.bezelStyle = .rounded
        quitButton.setAccessibilityLabel("Quit Menu Bar Terminal")
        newSessionButton.bezelStyle = .rounded
        newSessionButton.target = self
        newSessionButton.action = #selector(newSession)
        newSessionButton.setAccessibilityLabel("New session")
        for (button, selector) in [(historyButton, #selector(openHistory)), (reopenButton, #selector(reopenLast)),
                                    (retryButton, #selector(retryShell))] {
            button.target = self; button.action = selector; button.bezelStyle = .rounded
        }
        retryButton.isHidden = true
        reopenButton.isEnabled = false
        let navigation = NSStackView(views: [reopenButton, historyButton])
        navigation.orientation = .vertical
        navigation.spacing = 4
        keepIdleButton.target = self
        keepIdleButton.action = #selector(toggleKeepIdle)
        starButton.target = self; starButton.action = #selector(toggleStar)
        starButton.setAccessibilityLabel("Star current session")
        overflowButton.addItem(withTitle: "More…")
        let discard = NSMenuItem(title: "Close without saving", action: #selector(discardSession), keyEquivalent: "")
        discard.target = self
        overflowButton.menu?.autoenablesItems = false
        overflowButton.menu?.delegate = self
        overflowButton.menu?.addItem(discard)
        discardMenuItem = discard
        overflowButton.setAccessibilityLabel("Session actions")
        let footer = NSStackView(views: [newSessionButton, retryButton, keepIdleButton, starButton, overflowButton, quitButton])
        footer.spacing = 12
        activityLabel.font = .systemFont(ofSize: 11)
        activityLabel.textColor = .secondaryLabelColor
        activityLabel.setAccessibilityLabel("Shell activity")
        let stack = NSStackView(views: [terminalContainer, activityLabel, shortcutRow, message, footer, navigation])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
            message.widthAnchor.constraint(equalTo: stack.widthAnchor),
            terminalContainer.widthAnchor.constraint(equalTo: stack.widthAnchor),
            terminalContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 140)
        ])
        historyScroll.hasVerticalScroller = true
        historyScroll.drawsBackground = false
        historyScroll.translatesAutoresizingMaskIntoConstraints = false
        historyRows.orientation = .vertical
        historyRows.alignment = .leading
        historyRows.spacing = 12
        historyRows.translatesAutoresizingMaskIntoConstraints = false
        historyScroll.documentView = historyRows
        terminalContainer.addSubview(historyScroll)
        NSLayoutConstraint.activate([
            historyScroll.leadingAnchor.constraint(equalTo: terminalContainer.leadingAnchor),
            historyScroll.trailingAnchor.constraint(equalTo: terminalContainer.trailingAnchor),
            historyScroll.topAnchor.constraint(equalTo: terminalContainer.topAnchor),
            historyScroll.bottomAnchor.constraint(equalTo: terminalContainer.bottomAnchor),
            historyRows.leadingAnchor.constraint(equalTo: historyScroll.contentView.leadingAnchor),
            historyRows.trailingAnchor.constraint(equalTo: historyScroll.contentView.trailingAnchor),
            historyRows.topAnchor.constraint(equalTo: historyScroll.contentView.topAnchor)
        ])
        historyScroll.isHidden = true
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
        historyButton.isEnabled = !replacing
        reopenButton.isEnabled = !replacing && !historyItems.isEmpty
        for button in historyButtons.keys { button.isEnabled = !replacing }
        for button in historyStars.keys { button.isEnabled = !replacing }
        for (button, id) in historyDeletes { button.isEnabled = !replacing && historyItems.first(where: { $0.id == id })?.starred == false }
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
        showActivity(terminal?.statusText ?? "")
    }

    public func showSessionError(_ error: String?) {
        visibleError = error
        retryButton.isHidden = terminal?.lastError == nil
        message.stringValue = error
            ?? "Click outside or use the shortcut to hide. Escape goes to the terminal."
        message.textColor = error == nil ? .secondaryLabelColor : .systemRed
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Session launch error")
    }

    public func showActivity(_ text: String) {
        keepIdleButton.state = terminal?.keepIdle == true ? .on : .off
        starButton.state = terminal?.starred == true ? .on : .off
        starButton.isEnabled = terminal?.isChangingStar != true && terminal?.isReplacing != true && terminal?.isSavingTransition != true
        discardMenuItem?.isEnabled = terminal?.starred != true && terminal?.isChangingStar != true && terminal?.isReplacing != true && terminal?.isSavingTransition != true
        activityLabel.stringValue = text
        activityLabel.toolTip = text
    }

    public func focusInitialControl() {
        if !isShowingHistory { terminal?.focus() }
    }

    public func attachTerminal() {
        _ = view
        view.layoutSubtreeIfNeeded()
        if !isShowingHistory { terminal?.attach(to: terminalContainer) }
        if !isShowingHistory { terminal?.openTerminal() }
    }

    public func showNotice(_ text: String) {
        _ = view
        message.stringValue = text; message.textColor = .secondaryLabelColor
    }
    public func setHistoryBusy(_ busy: Bool) {
        isHistoryBusy = busy
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
    }
    private var historyActionsEnabled: Bool { !isHistoryBusy && terminal?.isReplacing != true }
    private func historyAction(_ title: String, _ action: Selector, id: String) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.identifier = NSUserInterfaceItemIdentifier(id)
        button.setAccessibilityLabel(title)
        button.isEnabled = historyActionsEnabled
        button.setContentHuggingPriority(.required, for: .horizontal)
        return button
    }
    private func addHistoryRow(_ views: [NSView]) {
        let row = NSStackView(views: views)
        row.distribution = .fill
        row.spacing = 8
        historyRows.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
    }
    public func updateHistory(_ items: [SavedSession], recentlyDeleted: [SavedSession] = []) {
        _ = view
        historyItems = items
        recentlyDeletedItems = recentlyDeleted
        reopenButton.isEnabled = !items.isEmpty && terminal?.isReplacing != true
        for row in historyRows.arrangedSubviews { historyRows.removeArrangedSubview(row); row.removeFromSuperview() }
        historyButtons.removeAll(); historyStars.removeAll(); historyDeletes.removeAll()
        recoveryRestores.removeAll(); recoveryPurges.removeAll()
        if !recentlyDeleted.isEmpty {
            let disclosure = historyAction("\(recoveryExpanded ? "Hide" : "Show") Recently deleted (\(recentlyDeleted.count))", #selector(toggleRecovery), id: "recovery-disclosure")
            disclosure.setAccessibilityValue(recoveryExpanded ? "Expanded" : "Collapsed")
            let purgeAll = historyAction("Delete all", #selector(purgeRecovery), id: "recovery-delete-all")
            purgeAll.setAccessibilityLabel("Permanently delete all Recently deleted archives")
            addHistoryRow([disclosure, NSView(), purgeAll])
            if recoveryExpanded {
                for item in recentlyDeleted {
                    let title = item.title.isEmpty ? "Saved session" : item.title
                    let label = HistoryMetadataField(labelWithString: title)
                    label.lineBreakMode = .byTruncatingTail; label.toolTip = title
                    label.setContentHuggingPriority(.defaultLow, for: .horizontal)
                    let restore = historyAction("Restore", #selector(restoreRecoveryItem(_:)), id: "recovery-restore-\(item.id)")
                    restore.setAccessibilityLabel("Restore: " + title)
                    let purge = historyAction("Delete permanently", #selector(purgeRecoveryItem(_:)), id: "recovery-purge-\(item.id)")
                    purge.setAccessibilityLabel("Delete permanently: " + title)
                    recoveryRestores[restore] = item.id; recoveryPurges[purge] = item.id
                    addHistoryRow([label, restore, purge])
                }
            }
        } else { recoveryExpanded = false }
        if isBulkDeletionPresented {
            let heading = NSTextField(labelWithString: "Delete all unstarred archives?")
            heading.font = .systemFont(ofSize: 12, weight: .semibold)
            historyRows.addArrangedSubview(heading)
            let option = NSButton(checkboxWithTitle: "Move to Recently deleted", target: self, action: #selector(toggleBulkRecovery(_:)))
            option.identifier = NSUserInterfaceItemIdentifier("bulk-recovery-option")
            option.state = bulkRecoveryEnabled ? .on : .off; option.isEnabled = historyActionsEnabled
            historyRows.addArrangedSubview(option)
            let outcome = NSTextField(wrappingLabelWithString: bulkRecoveryEnabled
                ? "Move unstarred archives to Recently deleted for 30 minutes. Starred archives are kept."
                : "Permanently delete unstarred archives now. They cannot be restored. Starred archives are kept.")
            outcome.identifier = NSUserInterfaceItemIdentifier("bulk-deletion-outcome")
            historyRows.addArrangedSubview(outcome)
            outcome.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
            addHistoryRow([NSView(), historyAction("Cancel", #selector(cancelBulkDeletion), id: "bulk-deletion-cancel"),
                historyAction(bulkRecoveryEnabled ? "Move to Recently deleted" : "Delete permanently", #selector(confirmBulkDeletion), id: "bulk-deletion-confirm")])
        } else {
            let bulk = historyAction("Delete all archives…", #selector(presentBulkDeletion), id: "archive-delete-all")
            bulk.isEnabled = historyActionsEnabled && items.contains { !$0.starred }
            historyRows.addArrangedSubview(bulk)
        }
        if items.isEmpty { historyRows.addArrangedSubview(NSTextField(labelWithString: "No archived sessions yet.")) }
        for item in items {
            let title = item.title.isEmpty ? "Saved session" : item.title
            let button = HistoryTitleButton(title: title, target: self, action: #selector(selectArchive(_:)))
            button.isBordered = false
            button.alignment = .left
            button.lineBreakMode = .byTruncatingTail
            button.toolTip = title
            button.isEnabled = historyActionsEnabled
            historyButtons[button] = item.id
            let star = NSButton(checkboxWithTitle: "Star", target: self, action: #selector(toggleHistoryStar(_:)))
            star.state = item.starred ? .on : .off
            star.isEnabled = historyActionsEnabled
            star.setAccessibilityLabel("Star " + title)
            historyStars[star] = item.id
            let delete = NSButton(title: "Delete", target: self, action: #selector(deleteHistoryItem(_:)))
            delete.isEnabled = !item.starred && historyActionsEnabled
            delete.setAccessibilityLabel("Move to Recently deleted: " + title)
            historyDeletes[delete] = item.id
            let row = NSStackView(views: [button, star, delete])
            row.distribution = .fill
            row.spacing = 8
            historyRows.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
            button.setContentHuggingPriority(.defaultLow, for: .horizontal)
            star.setContentHuggingPriority(.required, for: .horizontal)
            delete.setContentHuggingPriority(.required, for: .horizontal)
            let metadata = HistoryMetadataField(labelWithString: item.directory + " · " + item.updated.formatted())
            metadata.lineBreakMode = .byTruncatingMiddle
            metadata.font = .systemFont(ofSize: 11)
            metadata.textColor = .secondaryLabelColor
            metadata.toolTip = metadata.stringValue
            historyRows.addArrangedSubview(metadata)
            metadata.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
        }
    }
    public func showHistory() {
        _ = view
        guard !isShowingHistory else { return }
        isShowingHistory = true
        recoveryExpanded = false; isBulkDeletionPresented = false; bulkRecoveryEnabled = false
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
        terminal?.hideTerminalView()
        terminal?.detach()
        historyScroll.isHidden = false
        historyButton.title = "Back"
    }
    public func showTerminal() {
        _ = view
        guard isShowingHistory else { return }
        isShowingHistory = false
        isBulkDeletionPresented = false; bulkRecoveryEnabled = false
        historyScroll.isHidden = true
        historyButton.title = "History"
        if view.window != nil { terminal?.openTerminal(); terminal?.attach(to: terminalContainer); terminal?.focus() }
    }
    public func menuWillOpen(_ menu: NSMenu) {
        isTrackingSessionMenu = true; onSessionMenuTracking?(true)
    }
    public func menuDidClose(_ menu: NSMenu) {
        isTrackingSessionMenu = false; onSessionMenuTracking?(false)
    }
    @objc private func toggleStar() {
        guard let terminal else { return }
        let value = starButton.state == .on
        Task {
            do { try await terminal.setStar(value) }
            catch { showSessionError(error.localizedDescription) }
            showActivity(terminal.statusText)
        }
    }
    @objc private func discardSession() {
        guard let terminal else { return }
        Task {
            do { try await terminal.closeWithoutSaving() }
            catch { showSessionError(error.localizedDescription) }
            showActivity(terminal.statusText)
        }
    }
    @objc private func toggleHistoryStar(_ sender: NSButton) {
        if let id = historyStars[sender] { sender.isEnabled = false; onHistoryStar?(id, sender.state == .on) }
    }
    @objc private func deleteHistoryItem(_ sender: NSButton) {
        if let id = historyDeletes[sender] { sender.isEnabled = false; onDeleteArchive?(id) }
    }
    @objc private func toggleRecovery() {
        recoveryExpanded.toggle(); updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
    }
    @objc private func restoreRecoveryItem(_ sender: NSButton) {
        if let id = recoveryRestores[sender] { onRestoreArchive?(id) }
    }
    @objc private func purgeRecoveryItem(_ sender: NSButton) {
        if let id = recoveryPurges[sender] { onPurgeArchive?(id) }
    }
    @objc private func purgeRecovery() { onPurgeRecentlyDeleted?() }
    @objc private func presentBulkDeletion() {
        isBulkDeletionPresented = true; bulkRecoveryEnabled = false
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
    }
    @objc private func toggleBulkRecovery(_ sender: NSButton) {
        bulkRecoveryEnabled = sender.state == .on
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
    }
    @objc private func cancelBulkDeletion() {
        isBulkDeletionPresented = false; bulkRecoveryEnabled = false
        updateHistory(historyItems, recentlyDeleted: recentlyDeletedItems)
    }
    public func cancelHistoryActions() {
        if isBulkDeletionPresented { cancelBulkDeletion() }
    }
    @objc private func confirmBulkDeletion() {
        let recoverable = bulkRecoveryEnabled
        cancelBulkDeletion(); onDeleteAllArchives?(recoverable)
    }
    @objc private func toggleKeepIdle() { terminal?.keepIdle = keepIdleButton.state == .on }
    @objc private func openHistory() { if isShowingHistory { showTerminal() } else { onHistory?() } }
    @objc private func reopenLast() { onReopenLast?() }
    @objc private func retryShell() { terminal?.start(); showSessionError(terminal?.lastError) }
    @objc private func selectArchive(_ sender: NSButton) { if let id = historyButtons[sender] { onSelectArchive?(id) } }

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
