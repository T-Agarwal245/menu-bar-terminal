import AppKit
import TerminalCore

/// The current shortcut, drawn as a quiet keycap. Clicking it records a new
/// one; clicking again or pressing Escape cancels.
@MainActor final class ShortcutRecorder: NSButton {
    var onRecord: ((Shortcut) -> Void)?
    var onCancel: (() -> Void)?
    var onRecordingChanged: ((Bool) -> Void)?
    private(set) var isRecording = false
    var shortcutTitle = "" { didSet { refresh() } }

    override var acceptsFirstResponder: Bool { true }

    func configure() {
        PopupStyle.applyToolbarBezel(self)
        controlSize = .small
        imagePosition = .imageLeading
        imageHugsTitle = true
        setAccessibilityLabel("Change popup keyboard shortcut")
        refresh()
    }

    private func refresh() {
        let recording = isRecording
        let text = recording ? "Type shortcut" : shortcutTitle
        attributedTitle = NSAttributedString(string: text, attributes: [
            .font: recording ? NSFont.systemFont(ofSize: NSFont.smallSystemFontSize, weight: .medium)
                             : NSFont.monospacedSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .medium),
            .foregroundColor: recording ? NSColor.controlAccentColor : NSColor.secondaryLabelColor])
        image = PopupStyle.symbol(recording ? "xmark.circle.fill" : "keyboard", recording ? "Cancel" : "Shortcut", size: 11)
        contentTintColor = recording ? .controlAccentColor : .secondaryLabelColor
        toolTip = recording ? "Press a key with Control, Option, or Command. Click or press Escape to cancel."
                            : "Popup shortcut. Click to change it."
        setAccessibilityValue(recording ? "Recording" : shortcutTitle)
    }

    func beginRecording() {
        guard !isRecording else { cancelRecording(); return }
        isRecording = true
        refresh()
        onRecordingChanged?(true)
        window?.makeFirstResponder(self)
    }

    func endRecording() {
        guard isRecording else { return }
        isRecording = false
        refresh()
        onRecordingChanged?(false)
    }

    func cancelRecording() {
        guard isRecording else { return }
        endRecording()
        onCancel?()
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned && isRecording { cancelRecording() }
        return resigned
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if isRecording { keyDown(with: event); return true }
        return super.performKeyEquivalent(with: event)
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else { super.keyDown(with: event); return }
        if event.keyCode == 53 { cancelRecording(); return }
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

@MainActor final class HistoryStackView: NSStackView {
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

@MainActor public final class PopupViewController: NSViewController, NSMenuDelegate, NSSearchFieldDelegate {
    private let starButton = NSButton(title: "Star", target: nil, action: nil)
    private let overflowButton = NSPopUpButton(frame: .zero, pullsDown: true)
    private var discardMenuItem: NSMenuItem?
    private var openAtLoginMenuItem: NSMenuItem?
    private var checkForUpdatesMenuItem: NSMenuItem?
    /// When nil, the "Check for Updates…" item stays hidden.
    public var onCheckForUpdates: (() -> Void)? {
        didSet { checkForUpdatesMenuItem?.isHidden = onCheckForUpdates == nil }
    }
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
    private let keepIdleButton = NSButton(title: "Keep idle", target: nil, action: nil)
    public var onShortcut: ((Shortcut) -> Void)?
    public var onNewSession: (() -> Void)?
    private let newSessionButton = NSButton(title: "New session", target: nil, action: nil)
    public var onQuit: (() -> Void)?
    private let quitButton = NSButton(title: "Quit", target: nil, action: nil)
    private let pinButton = NSButton(title: "Pin", target: nil, action: nil)
    /// While pinned, clicking outside the popup leaves it open.
    public var isPinned: Bool {
        get { pinButton.state == .on }
        set { pinButton.state = newValue ? .on : .off; PopupStyle.refreshToggle(pinButton) }
    }
    private let recorder = ShortcutRecorder(title: "", target: nil, action: nil)
    private let message = NSTextField(wrappingLabelWithString: "")
    private let activityLabel = NSTextField(labelWithString: "Starting shell integration.")
    public var onShortcutRecording: ((Bool) -> Void)?
    public var terminal: TerminalAdapter?
    let terminalContainer = TerminalHostView()
    let historyScroll = NSScrollView()
    let historyRows = HistoryStackView()
    let modeControl = NSSegmentedControl()
    private let noticeBanner = PopupBannerView(style: .warning)
    private let confirmationSlot = NSStackView()
    private let reopenButton = NSButton(title: "Reopen last", target: nil, action: nil)
    private let retryButton = NSButton(title: "Retry shell", target: nil, action: nil)
    let searchField = NSSearchField()
    var searchResults: [UUID: SearchSnippet] = [:]
    var detailButtons: [NSButton: UUID] = [:]
    public var onSearch: ((String) -> Void)?
    public var onMoreHistory: (() -> Void)?
    public var onDetails: ((UUID) -> Void)?
    public var onLeaveDetails: (() -> Void)?
    public internal(set) var isExporting = false
    public var onExportTracking: ((Bool) -> Void)?
    public var hasMoreHistory = false
    public var historyAvailability: (any: Bool, unstarred: Bool)?
    public internal(set) var isShowingDetails = false
    var detailsID: UUID?
    var detailsSnapshot: RenderedSnapshot?
    let detailsContainer = NSView()
    let detailsText = NSTextView()
    let detailsMetadata = NSTextView()
    var detailsMetadataValue: SavedSession?
    var historyScrollPoint = NSPoint.zero
    var detailsHistoryAnchor: NSUserInterfaceItemIdentifier?
    var detailsHistoryOffset: CGFloat = 0
    var scrollObserver: NSObjectProtocol?
    public var historyQuery: String { searchField.stringValue }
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
        confirmationDetail = detail
        let historySwitch = action == "Open session"
        let newSessionSwitch = action == "Stop Work and Start New Session"
        // An inline banner between the terminal and the status bar: the terminal
        // stays visible and is never covered, like a Safari or Xcode info bar.
        let banner = PopupBannerView(style: historySwitch ? .info : .warning)
        banner.setAccessibilityElement(true)
        banner.setAccessibilityRole(.group)
        banner.setAccessibilityLabel(title)
        banner.setAccessibilityHelp(detail)
        let heading = NSTextField(labelWithString: historySwitch ? title : "Will terminate all tasks")
        heading.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        heading.textColor = .labelColor
        heading.lineBreakMode = .byTruncatingTail
        let summary = detail.contains("Nothing from this session will be archived")
            ? "Nothing from this session will be archived."
            : "Only previously completed work will be archived."
        let explanation = NSTextField(wrappingLabelWithString: historySwitch ? detail : summary)
        explanation.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        explanation.textColor = .secondaryLabelColor
        explanation.maximumNumberOfLines = 2
        explanation.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let text = NSStackView(views: (historySwitch || newSessionSwitch) ? [heading, explanation] : [heading])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2
        text.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelConfirmationAction))
        cancel.bezelStyle = .rounded
        cancel.controlSize = .regular
        cancel.keyEquivalent = "\r"
        let approve = NSButton(title: historySwitch ? action : (action == "Quit and Stop Work" ? "Quit" : "New session"),
                               target: self, action: #selector(approveConfirmation))
        approve.identifier = NSUserInterfaceItemIdentifier("confirmation-approve")
        approve.bezelStyle = .rounded
        approve.controlSize = .regular
        approve.hasDestructiveAction = !historySwitch
        for button in [cancel, approve] { button.setContentHuggingPriority(.required, for: .horizontal) }
        banner.setContent([text, NSView(), cancel, approve])
        confirmationSlot.addArrangedSubview(banner)
        confirmationSlot.isHidden = false
        confirmationView = banner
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
        confirmationSlot.removeArrangedSubview(overlay)
        overlay.removeFromSuperview()
        confirmationSlot.isHidden = true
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

        // Toolbar: view switcher on the left, session actions on the right.
        modeControl.segmentStyle = .automatic
        modeControl.trackingMode = .selectOne
        modeControl.segmentCount = 2
        for (index, (label, symbol)) in [("Terminal", "terminal"), ("History", "clock")].enumerated() {
            modeControl.setLabel(label, forSegment: index)
            modeControl.setImage(PopupStyle.symbol(symbol, label, size: 11), forSegment: index)
            modeControl.setImageScaling(.scaleProportionallyDown, forSegment: index)
            modeControl.setWidth(0, forSegment: index)
        }
        modeControl.selectedSegment = 0
        modeControl.target = self
        modeControl.action = #selector(switchPopupView)
        modeControl.setAccessibilityLabel("View")
        modeControl.setContentHuggingPriority(.required, for: .horizontal)

        PopupStyle.toolbarButton(reopenButton, symbol: "clock.arrow.circlepath", tip: "Reopen the last saved session")
        reopenButton.target = self; reopenButton.action = #selector(reopenLast)
        reopenButton.isEnabled = false
        PopupStyle.toolbarButton(newSessionButton, symbol: "plus", tip: "New session")
        newSessionButton.target = self; newSessionButton.action = #selector(newSession)
        newSessionButton.setAccessibilityLabel("New session")
        PopupStyle.toolbarToggle(starButton, symbol: "star", onSymbol: "star.fill", tip: "Star this session to keep its archive")
        starButton.target = self; starButton.action = #selector(toggleStar)
        starButton.setAccessibilityLabel("Star current session")
        PopupStyle.toolbarToggle(keepIdleButton, symbol: "cup.and.saucer", onSymbol: "cup.and.saucer.fill", tip: "Keep idle: keep this shell alive while it is idle")
        keepIdleButton.target = self; keepIdleButton.action = #selector(toggleKeepIdle)
        keepIdleButton.setAccessibilityLabel("Keep idle")

        overflowButton.addItem(withTitle: "More…")
        overflowButton.item(at: 0)?.image = PopupStyle.symbol("ellipsis.circle", "Session actions")
        overflowButton.imagePosition = .imageOnly
        (overflowButton.cell as? NSPopUpButtonCell)?.arrowPosition = .noArrow
        PopupStyle.applyToolbarBezel(overflowButton)
        overflowButton.toolTip = "More actions"
        overflowButton.menu?.autoenablesItems = false
        overflowButton.menu?.delegate = self
        for (title, action, symbol) in [("Copy all output", #selector(copyLiveOutput), "doc.on.doc"),
                                        ("Export text…", #selector(exportLiveOutput), "square.and.arrow.up")] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: ""); item.target = self
            item.image = PopupStyle.symbol(symbol, title)
            overflowButton.menu?.addItem(item)
        }
        overflowButton.menu?.addItem(.separator())
        let discard = NSMenuItem(title: "Close without saving", action: #selector(discardSession), keyEquivalent: "")
        discard.target = self
        discard.image = PopupStyle.symbol("xmark.bin", "Close without saving")
        overflowButton.menu?.addItem(discard)
        discardMenuItem = discard
        overflowButton.menu?.addItem(.separator())
        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleOpenAtLogin), keyEquivalent: "")
        login.target = self
        overflowButton.menu?.addItem(login)
        openAtLoginMenuItem = login
        let updates = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updates.target = self
        updates.image = PopupStyle.symbol("arrow.down.circle", "Check for Updates")
        updates.isHidden = onCheckForUpdates == nil
        overflowButton.menu?.addItem(updates)
        checkForUpdatesMenuItem = updates
        overflowButton.setAccessibilityLabel("Session actions")
        overflowButton.setContentHuggingPriority(.required, for: .horizontal)

        PopupStyle.toolbarToggle(pinButton, symbol: "pin", onSymbol: "pin.fill", tip: "Pin: keep the popup open when you click outside it")
        pinButton.target = self; pinButton.action = #selector(togglePin)
        pinButton.setAccessibilityLabel("Pin popup open")

        PopupStyle.toolbarButton(quitButton, symbol: "power", tip: "Quit Menu Bar Terminal")
        quitButton.target = self; quitButton.action = #selector(quitApp)
        quitButton.setAccessibilityLabel("Quit Menu Bar Terminal")

        let sessionGroup = NSStackView(views: [reopenButton, newSessionButton, starButton, keepIdleButton, overflowButton])
        sessionGroup.spacing = 2
        let toolbarDivider = NSBox()
        toolbarDivider.boxType = .separator
        toolbarDivider.heightAnchor.constraint(equalToConstant: 16).isActive = true
        toolbarDivider.widthAnchor.constraint(equalToConstant: 1).isActive = true
        let toolbarSpacer = NSView()
        toolbarSpacer.setContentHuggingPriority(.init(1), for: .horizontal)
        let toolbar = NSStackView(views: [modeControl, toolbarSpacer, sessionGroup, toolbarDivider, pinButton, quitButton])
        toolbar.spacing = 8
        toolbar.alignment = .centerY
        toolbar.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 10)
        toolbar.heightAnchor.constraint(equalToConstant: 40).isActive = true

        // Error and notice banner, shown only when there is something to say.
        message.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        message.alignment = .left
        message.maximumNumberOfLines = 2
        message.lineBreakMode = .byTruncatingTail
        message.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        message.setContentHuggingPriority(.defaultLow, for: .horizontal)
        retryButton.target = self; retryButton.action = #selector(retryShell)
        retryButton.bezelStyle = .rounded
        retryButton.controlSize = .small
        retryButton.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        retryButton.isHidden = true
        retryButton.setContentHuggingPriority(.required, for: .horizontal)
        noticeBanner.setContent([message, retryButton])
        noticeBanner.isHidden = true

        confirmationSlot.orientation = .vertical
        confirmationSlot.spacing = 0
        confirmationSlot.isHidden = true

        // Status bar: shell activity on the left, the popup shortcut on the right.
        activityLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        activityLabel.textColor = .secondaryLabelColor
        activityLabel.lineBreakMode = .byTruncatingMiddle
        activityLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        activityLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        activityLabel.setAccessibilityLabel("Shell activity")
        recorder.configure()
        recorder.target = self
        recorder.action = #selector(recordShortcut)
        recorder.onRecord = { [weak self] value in self?.onShortcut?(value) }
        recorder.onCancel = { [weak self] in self?.focusInitialControl() }
        recorder.onRecordingChanged = { [weak self] recording in self?.onShortcutRecording?(recording) }
        recorder.setContentHuggingPriority(.required, for: .horizontal)
        let statusSpacer = NSView()
        statusSpacer.setContentHuggingPriority(.init(1), for: .horizontal)
        let statusBar = NSStackView(views: [activityLabel, statusSpacer, recorder])
        statusBar.spacing = 8
        statusBar.alignment = .centerY
        statusBar.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 10)
        statusBar.heightAnchor.constraint(equalToConstant: 30).isActive = true

        let topDivider = NSBox(), bottomDivider = NSBox()
        topDivider.boxType = .separator; bottomDivider.boxType = .separator
        terminalContainer.setContentHuggingPriority(.defaultLow, for: .vertical)
        let stack = NSStackView(views: [toolbar, topDivider, terminalContainer, noticeBanner, confirmationSlot, bottomDivider, statusBar])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: view.topAnchor),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            terminalContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 140)
        ])
        for row in [toolbar, topDivider, terminalContainer, noticeBanner, confirmationSlot, bottomDivider, statusBar] {
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        terminalContainer.onAppearanceChange = { [weak self] in self?.terminal?.applyNativeColors() }

        historyScroll.hasVerticalScroller = true
        historyScroll.autohidesScrollers = true
        historyScroll.drawsBackground = false
        historyScroll.translatesAutoresizingMaskIntoConstraints = false
        historyRows.orientation = .vertical
        historyRows.alignment = .leading
        historyRows.spacing = 2
        historyRows.edgeInsets = NSEdgeInsets(top: 4, left: 0, bottom: 12, right: 0)
        historyRows.translatesAutoresizingMaskIntoConstraints = false
        historyScroll.documentView = historyRows
        terminalContainer.addSubview(historyScroll)
        searchField.placeholderString = "Search commands and output"
        searchField.delegate = self
        searchField.setAccessibilityLabel("Search History")
        searchField.translatesAutoresizingMaskIntoConstraints = false
        terminalContainer.addSubview(searchField)
        NSLayoutConstraint.activate([
            searchField.topAnchor.constraint(equalTo: terminalContainer.topAnchor, constant: 12),
            searchField.leadingAnchor.constraint(equalTo: terminalContainer.leadingAnchor, constant: 16),
            searchField.trailingAnchor.constraint(equalTo: terminalContainer.trailingAnchor, constant: -16),
            historyScroll.leadingAnchor.constraint(equalTo: terminalContainer.leadingAnchor, constant: 8),
            historyScroll.trailingAnchor.constraint(equalTo: terminalContainer.trailingAnchor, constant: -8),
            historyScroll.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 8),
            historyScroll.bottomAnchor.constraint(equalTo: terminalContainer.bottomAnchor),
            historyRows.leadingAnchor.constraint(equalTo: historyScroll.contentView.leadingAnchor),
            historyRows.trailingAnchor.constraint(equalTo: historyScroll.contentView.trailingAnchor),
            historyRows.topAnchor.constraint(equalTo: historyScroll.contentView.topAnchor)
        ])
        historyScroll.isHidden = true
        searchField.isHidden = true
        historyScroll.contentView.postsBoundsChangedNotifications = true
        scrollObserver = NotificationCenter.default.addObserver(forName:NSView.boundsDidChangeNotification, object:historyScroll.contentView, queue:.main) { [weak self] _ in
            MainActor.assumeIsolated { self?.loadMoreIfNeeded() }
        }
        setupDetails()
        recorder.nextKeyView = newSessionButton
        newSessionButton.nextKeyView = quitButton
    }

    public func showShortcut(_ shortcut: Shortcut, error: String? = nil) {
        _ = view
        visibleError = error
        recorder.shortcutTitle = shortcut.display
        message.stringValue = error ?? "Click outside or use the shortcut to hide. Escape goes to the terminal."
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Shortcut registration error")
        updateNoticeBanner(isError: error != nil)
    }

    public func showReplacementState(_ replacing: Bool) {
        newSessionButton.isEnabled = !replacing
        modeControl.isEnabled = !replacing
        reopenButton.isEnabled = !replacing && (historyAvailability?.any ?? !historyItems.isEmpty)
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
        message.setAccessibilityLabel(error == nil ? "Popup keyboard help" : "Session launch error")
        updateNoticeBanner(isError: error != nil)
    }

    /// Keyboard help lives in the tooltips; the banner only
    /// appears for errors, notices, or a shell that needs a retry.
    private func updateNoticeBanner(isError: Bool, isNotice: Bool = false) {
        noticeBanner.style = isError || !retryButton.isHidden ? .warning : .info
        message.textColor = isError ? .labelColor : .secondaryLabelColor
        message.toolTip = message.stringValue
        noticeBanner.isHidden = !(isError || isNotice || !retryButton.isHidden)
    }

    public func showActivity(_ text: String) {
        keepIdleButton.state = terminal?.keepIdle == true ? .on : .off
        starButton.state = terminal?.starred == true ? .on : .off
        PopupStyle.refreshToggle(keepIdleButton); PopupStyle.refreshToggle(starButton)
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
        message.stringValue = text
        message.setAccessibilityLabel("Popup notice")
        updateNoticeBanner(isError: false, isNotice: !text.isEmpty)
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
        PopupStyle.textAction(button)
        return button
    }
    private func addHistoryRow(_ views: [NSView]) {
        let row = NSStackView(views: views)
        row.distribution = .fill
        row.spacing = 8
        row.edgeInsets = NSEdgeInsets(top: 2, left: 8, bottom: 2, right: 8)
        historyRows.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
    }
    public func updateHistory(_ items: [SavedSession], recentlyDeleted: [SavedSession] = []) {
        _ = view
        historyItems = items
        recentlyDeletedItems = recentlyDeleted
        reopenButton.isEnabled = (historyAvailability?.any ?? !items.isEmpty) && terminal?.isReplacing != true
        for row in historyRows.arrangedSubviews { historyRows.removeArrangedSubview(row); row.removeFromSuperview() }
        historyButtons.removeAll(); historyStars.removeAll(); historyDeletes.removeAll(); detailButtons.removeAll()
        recoveryRestores.removeAll(); recoveryPurges.removeAll()
        if !recentlyDeleted.isEmpty {
            let disclosure = historyAction("Recently deleted (\(recentlyDeleted.count))", #selector(toggleRecovery), id: "recovery-disclosure")
            PopupStyle.textAction(disclosure, symbol: recoveryExpanded ? "chevron.down" : "chevron.right")
            disclosure.setAccessibilityLabel("\(recoveryExpanded ? "Hide" : "Show") Recently deleted (\(recentlyDeleted.count))")
            disclosure.setAccessibilityValue(recoveryExpanded ? "Expanded" : "Collapsed")
            let purgeAll = historyAction("Delete all", #selector(purgeRecovery), id: "recovery-delete-all")
            PopupStyle.textAction(purgeAll, destructive: true)
            purgeAll.setAccessibilityLabel("Permanently delete all Recently deleted archives")
            addHistoryRow([disclosure, NSView(), purgeAll])
            if recoveryExpanded {
                for item in recentlyDeleted {
                    let title = item.title.isEmpty ? "Saved session" : item.title
                    let label = HistoryMetadataField(labelWithString: title)
                    label.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
                    label.textColor = .secondaryLabelColor
                    label.lineBreakMode = .byTruncatingTail; label.toolTip = title
                    label.setContentHuggingPriority(.defaultLow, for: .horizontal)
                    label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
                    let restore = historyAction("Restore", #selector(restoreRecoveryItem(_:)), id: "recovery-restore-\(item.id)")
                    PopupStyle.rowButton(restore, symbol: "arrow.uturn.backward", tip: "Restore to History")
                    restore.setAccessibilityLabel("Restore: " + title)
                    let purge = historyAction("Delete permanently", #selector(purgeRecoveryItem(_:)), id: "recovery-purge-\(item.id)")
                    PopupStyle.rowButton(purge, symbol: "xmark.bin", tip: "Delete permanently")
                    purge.setAccessibilityLabel("Delete permanently: " + title)
                    recoveryRestores[restore] = item.id; recoveryPurges[purge] = item.id
                    let titleRow = NSStackView(views: [label, restore, purge])
                    titleRow.spacing = 2
                    titleRow.distribution = .fill
                    var lines: [NSView] = [titleRow]
                    if let deadline = item.deleteAfter {
                        let minutes = max(1, Int(deadline.timeIntervalSinceNow / 60))
                        let note = HistoryMetadataField(labelWithString: item.directory + " · removed in \(minutes) min")
                        note.font = .systemFont(ofSize: 11)
                        note.textColor = .tertiaryLabelColor
                        note.lineBreakMode = .byTruncatingMiddle
                        lines.append(note)
                    }
                    let row = HistoryRowView(lines: lines)
                    historyRows.addArrangedSubview(row)
                    row.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
                }
            }
            let divider = NSBox(); divider.boxType = .separator
            historyRows.addArrangedSubview(divider)
            divider.widthAnchor.constraint(equalTo: historyRows.widthAnchor, constant: -16).isActive = true
            historyRows.setCustomSpacing(8, after: divider)
        } else { recoveryExpanded = false }
        if isBulkDeletionPresented {
            let heading = NSTextField(labelWithString: "Delete all unstarred archives?")
            heading.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
            let option = NSButton(checkboxWithTitle: "Move to Recently deleted", target: self, action: #selector(toggleBulkRecovery(_:)))
            option.identifier = NSUserInterfaceItemIdentifier("bulk-recovery-option")
            option.controlSize = .small
            option.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            option.state = bulkRecoveryEnabled ? .on : .off; option.isEnabled = historyActionsEnabled
            let outcome = NSTextField(wrappingLabelWithString: bulkRecoveryEnabled
                ? "Move unstarred archives to Recently deleted for 30 minutes. Starred archives are kept."
                : "Permanently delete unstarred archives now. They cannot be restored. Starred archives are kept.")
            outcome.identifier = NSUserInterfaceItemIdentifier("bulk-deletion-outcome")
            outcome.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            outcome.textColor = .secondaryLabelColor
            outcome.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let text = NSStackView(views: [heading, outcome, option])
            text.orientation = .vertical; text.alignment = .leading; text.spacing = 4
            text.setContentHuggingPriority(.defaultLow, for: .horizontal)
            let cancel = historyAction("Cancel", #selector(cancelBulkDeletion), id: "bulk-deletion-cancel")
            let confirm = historyAction(bulkRecoveryEnabled ? "Move to Recently deleted" : "Delete permanently", #selector(confirmBulkDeletion), id: "bulk-deletion-confirm")
            for button in [cancel, confirm] {
                button.bezelStyle = .rounded; button.showsBorderOnlyWhileMouseInside = false
                button.controlSize = .regular; button.font = .systemFont(ofSize: NSFont.systemFontSize)
                button.contentTintColor = nil
            }
            confirm.hasDestructiveAction = !bulkRecoveryEnabled
            let buttons = NSStackView(views: [cancel, confirm])
            buttons.spacing = 8
            buttons.alignment = .bottom
            let banner = PopupBannerView(style: .warning, rounded: true)
            banner.setContent([text, buttons])
            historyRows.addArrangedSubview(banner)
            banner.widthAnchor.constraint(equalTo: historyRows.widthAnchor, constant: -8).isActive = true
            historyRows.setCustomSpacing(8, after: banner)
        } else {
            let bulk = historyAction("Delete all archives…", #selector(presentBulkDeletion), id: "archive-delete-all")
            bulk.isEnabled = historyActionsEnabled && (historyAvailability?.unstarred ?? items.contains { !$0.starred })
            let heading = PopupStyle.sectionHeading(historyQuery.isEmpty ? "Archived sessions" : "Matching archives")
            addHistoryRow([heading, NSView(), bulk])
        }
        if items.isEmpty {
            let empty = NSTextField(labelWithString: historyQuery.isEmpty ? "No archived sessions yet." : "No matching archives.")
            empty.textColor = .secondaryLabelColor
            empty.alignment = .center
            historyRows.addArrangedSubview(empty)
            empty.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
            historyRows.setCustomSpacing(4, after: empty)
        }
        for item in items {
            let title = item.title.isEmpty ? "Saved session" : item.title
            let button = HistoryTitleButton(title: title, target: self, action: #selector(selectArchive(_:)))
            button.isBordered = false
            button.alignment = .left
            button.lineBreakMode = .byTruncatingTail
            button.toolTip = title
            button.isEnabled = historyActionsEnabled
            button.attributedTitle = NSAttributedString(string: title, attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.labelColor,
                .paragraphStyle: PopupStyle.truncatingParagraph])
            historyButtons[button] = item.id
            let star = NSButton(title: "Star", target: self, action: #selector(toggleHistoryStar(_:)))
            PopupStyle.rowToggle(star, symbol: "star", onSymbol: "star.fill", tip: "Star to keep this archive")
            star.state = item.starred ? .on : .off
            PopupStyle.refreshToggle(star)
            star.isEnabled = historyActionsEnabled
            star.setAccessibilityLabel("Star " + title)
            historyStars[star] = item.id
            let details = historyAction("Details", #selector(inspectItem(_:)), id:"archive-details-\(item.id)")
            PopupStyle.rowButton(details, symbol: "info.circle", tip: "Show details and saved output")
            detailButtons[details] = item.id
            let delete = NSButton(title: "Delete", target: self, action: #selector(deleteHistoryItem(_:)))
            PopupStyle.rowButton(delete, symbol: "trash", tip: item.starred ? "Unstar to delete" : "Move to Recently deleted")
            delete.isEnabled = !item.starred && historyActionsEnabled
            delete.setAccessibilityLabel("Move to Recently deleted: " + title)
            historyDeletes[delete] = item.id
            let titleRow = NSStackView(views: [button, star, details, delete])
            titleRow.distribution = .fill
            titleRow.spacing = 2
            button.setContentHuggingPriority(.defaultLow, for: .horizontal)
            button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            var lines: [NSView] = [titleRow]
            if let snippet = searchResults[item.id] {
                let label = HistoryMetadataField(labelWithString: "")
                let text = NSMutableAttributedString(string:snippet.text, attributes:[.font:NSFont.systemFont(ofSize:11), .foregroundColor:NSColor.secondaryLabelColor])
                for range in snippet.highlights { text.addAttributes([.foregroundColor:NSColor.labelColor,.font:NSFont.boldSystemFont(ofSize:11)],range:range) }
                label.attributedStringValue = text; label.lineBreakMode = .byTruncatingTail
                label.toolTip = snippet.text; label.identifier = NSUserInterfaceItemIdentifier("search-snippet-\(item.id)")
                lines.append(label)
            }
            let metadata = HistoryMetadataField(labelWithString: item.directory + " · " + item.updated.formatted(date: .abbreviated, time: .shortened))
            metadata.lineBreakMode = .byTruncatingMiddle
            metadata.font = .systemFont(ofSize: 11)
            metadata.textColor = .secondaryLabelColor
            metadata.toolTip = item.directory + " · " + item.updated.formatted()
            lines.append(metadata)
            let row = HistoryRowView(lines: lines)
            row.identifier = NSUserInterfaceItemIdentifier("archive-row-\(item.id)")
            historyRows.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: historyRows.widthAnchor).isActive = true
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
        searchField.isHidden = false
        modeControl.selectedSegment = 1
        view.window?.makeFirstResponder(searchField)
    }
    public func showTerminal() {
        _ = view
        guard isShowingHistory else { return }
        if isShowingDetails { leaveDetails() }
        isShowingHistory = false
        isBulkDeletionPresented = false; bulkRecoveryEnabled = false
        historyScroll.isHidden = true
        searchField.isHidden = true
        modeControl.selectedSegment = 0
        if view.window != nil { terminal?.openTerminal(); terminal?.attach(to: terminalContainer); terminal?.focus() }
    }
    public func menuWillOpen(_ menu: NSMenu) {
        openAtLoginMenuItem?.state = LoginItem.isEnabled ? .on : .off
        isTrackingSessionMenu = true; onSessionMenuTracking?(true)
    }
    public func menuDidClose(_ menu: NSMenu) {
        isTrackingSessionMenu = false; onSessionMenuTracking?(false)
    }
    @objc private func toggleOpenAtLogin() {
        if let message = LoginItem.setEnabled(!LoginItem.isEnabled) { showNotice(message) }
        openAtLoginMenuItem?.state = LoginItem.isEnabled ? .on : .off
    }
    @objc private func checkForUpdates() { onCheckForUpdates?() }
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
        if isShowingDetails { leaveDetails() }
        if isBulkDeletionPresented { cancelBulkDeletion() }
    }
    @objc private func confirmBulkDeletion() {
        let recoverable = bulkRecoveryEnabled
        cancelBulkDeletion(); onDeleteAllArchives?(recoverable)
    }
    @objc private func togglePin() { PopupStyle.refreshToggle(pinButton) }
    @objc private func toggleKeepIdle() {
        terminal?.keepIdle = keepIdleButton.state == .on
        PopupStyle.refreshToggle(keepIdleButton)
    }
    @objc private func switchPopupView() {
        if modeControl.selectedSegment == 0 { showTerminal() }
        else if isShowingDetails { leaveDetails() }
        else if !isShowingHistory { onHistory?() }
        // History opens asynchronously; reflect what is actually showing until then.
        modeControl.selectedSegment = isShowingHistory ? 1 : 0
    }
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
        else if recorder.isRecording { recorder.cancelRecording() }
        else { terminal?.send("\u{1b}") }
    }
}
