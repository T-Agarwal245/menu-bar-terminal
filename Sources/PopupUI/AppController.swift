import AppKit
import OSLog
import TerminalCore

@MainActor public final class AppController: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    public let popover = NSPopover()
    public let content = PopupViewController()
    public let terminal: TerminalAdapter
    public let persistence: SessionPersistence
    public var saveErrorHandler: ((String) -> Void)?
    private var presentingSaveError = false
    public private(set) var statusItem: NSStatusItem?
    public let shortcuts: ShortcutCoordinator
    private let registrar: HotKeyRegistrar
    private let lifecycleLog = Logger(subsystem: "local.menubarterminal.app", category: "Lifecycle")
    /// Override only in native checks; production uses a native alert for external quit entry points.
    public var confirmQuit: (() -> Bool)?
    public var terminationReply: ((Bool) -> Void)?
    public var confirmNewSession: (() -> Bool)?
    /// Set by the app when an updater is available; adds "Check for Updates…" to the menus.
    public var checkForUpdates: (() -> Void)? {
        didSet {
            content.onCheckForUpdates = checkForUpdates == nil ? nil : { [weak self] in self?.checkForUpdatesNow() }
            checkForUpdatesMenuItem?.isHidden = checkForUpdates == nil
        }
    }
    private var checkForUpdatesMenuItem: NSMenuItem?
    private var decidingReplacement = false
    private var loadingArchive = false
    private var decidingQuit = false
    private var quitting = false
    private var previousApp: NSRunningApplication?
    private var restoreFocusOnClose = false
    private var didStart = false
    private var pendingShow = false
    private var presentationTask: Task<Void, Never>?

    public init(defaults: UserDefaults = .standard, storageRoot: URL? = nil, draftNow: (() -> TimeInterval)? = nil,
                storageNow: @escaping @Sendable () -> Date = Date.init) {
        terminal = TerminalAdapter(draftNow: draftNow)
        let root = storageRoot ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MenuBarTerminal", isDirectory: true)
        persistence = SessionPersistence(root: root, now: storageNow)
        registrar = HotKeyRegistrar()
        shortcuts = ShortcutCoordinator(registrar: registrar, preferences: ShortcutPreferences(defaults: defaults))
        super.init()
        terminal.persistence = persistence
        persistence.onError = { [weak self] message in
            guard let self, terminal.dismissalPhase != .saving else { return }
            showSaveError(message)
        }
        terminal.onDismissalError = { [weak self] identity, message in
            self?.showDismissalError(identity: identity, message: message)
        }
    }

    private func showSaveError(_ message: String) {
        if let saveErrorHandler { saveErrorHandler(message); return }
        guard !presentingSaveError else { return }
        presentingSaveError = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Could not save terminal output"
            alert.informativeText = message + " Your previous save is intact. Current output remains available for retry."
            alert.addButton(withTitle: "Retry")
            alert.addButton(withTitle: "Dismiss")
            let popup = popover.isShown ? content.view.window : nil
            let level = popup?.level
            popup?.level = .normal
            removeDismissalMonitors()
            NSApp.activate(ignoringOtherApps: true)
            let retry = alert.runModal() == .alertFirstButtonReturn
            if let level { popup?.level = level }
            if popover.isShown { installDismissalMonitors(); content.focusInitialControl() }
            presentingSaveError = false
            if retry { terminal.retrySave() }
        }
    }

    private func updateStatus() {
        content.showActivity(terminal.statusText)
        // Plain icon by default. A tick or warning only for work that finished
        // while the popup was closed; colour shows running work and Keep idle.
        // A question mark means the running command has stopped to ask something.
        let symbol: String, tint: NSColor?
        if terminal.session.isAwaitingInput {
            symbol = "questionmark.circle.fill"; tint = .systemOrange
        } else if terminal.session.activity == .running {
            symbol = "terminal.fill"; tint = .controlAccentColor
        } else if let result = terminal.unreadResult {
            symbol = result == 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
            tint = result == 0 ? .systemGreen : .systemRed
        } else if terminal.keepIdle {
            symbol = "terminal.fill"; tint = .systemOrange
        } else {
            symbol = "terminal"; tint = nil
        }
        let base = NSImage(systemSymbolName: symbol, accessibilityDescription: terminal.statusText)
        if let tint {
            // A white glyph on a coloured fill stays legible on light and dark menu bars.
            let image = base?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: symbol.hasPrefix("terminal") ? [tint] : [.white, tint]))
            image?.isTemplate = false
            statusItem?.button?.image = image
        } else {
            base?.isTemplate = true
            statusItem?.button?.image = base
        }
        statusItem?.button?.title = ""
        statusItem?.length = NSStatusItem.squareLength
        statusItem?.button?.toolTip = terminal.statusText
        statusItem?.button?.setAccessibilityLabel(terminal.statusText)
    }
    private func showDismissalError(identity: UUID, message: String) {
        Task { @MainActor in
            guard terminal.failedDismissal == identity, terminal.session.identity == identity else { return }
            let stable = await persistence.stableSave(terminal.logicalIdentity)
            guard terminal.failedDismissal == identity, terminal.session.identity == identity else { return }
            if let saveErrorHandler { saveErrorHandler(message); return }
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Could not save terminal output"
            alert.informativeText = message + " The shell is still available. Using the last stable save or discarding loses newer unsaved output."
            alert.addButton(withTitle: "Cancel dismissal and enable Keep idle")
            if stable != nil { alert.addButton(withTitle: "Use last stable save") }
            alert.addButton(withTitle: stable == nil ? "Discard without archive" : "Discard unsaved output")
            alert.buttons.first?.keyEquivalent = "\r"
            let popup = popover.isShown ? content.view.window : nil
            let level = popup?.level
            popup?.level = .normal
            removeDismissalMonitors()
            NSApp.activate(ignoringOtherApps: true)
            let response = alert.runModal()
            if let level { popup?.level = level }
            if popover.isShown { installDismissalMonitors() }
            let choice: TerminalAdapter.DismissalChoice
            if response == .alertFirstButtonReturn || response.rawValue < NSApplication.ModalResponse.alertFirstButtonReturn.rawValue {
                choice = .keepIdle
            } else if stable != nil && response == .alertSecondButtonReturn { choice = .stableSave }
            else { choice = .discard }
            await terminal.resolveDismissalFailure(choice, identity: identity)
        }
    }

    public func applicationDidFinishLaunching(_ notification: Notification) { start() }

    public func start() {
        guard !didStart else { return }
        didStart = true
        lifecycleLog.notice("Starting menu bar interface")
        NSApp.setActivationPolicy(.accessory)
        installMainMenu()
        NotificationCenter.default.addObserver(self, selector: #selector(applicationActivated),
            name: NSApplication.didBecomeActiveNotification, object: NSApp)
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        item.button?.image = NSImage(systemSymbolName: "terminal", accessibilityDescription: "Menu Bar Terminal")
        item.button?.image?.isTemplate = true
        item.button?.target = self
        item.button?.action = #selector(openFromIcon)
        item.button?.toolTip = "Menu Bar Terminal"
        item.button?.setAccessibilityLabel("Menu Bar Terminal")
        popover.behavior = .applicationDefined
        popover.animates = false
        popover.contentSize = NSSize(width: 760, height: 500)
        popover.contentViewController = content
        popover.delegate = self
        content.terminal = terminal
        terminal.onStatusChanged = { [weak self] in self?.updateStatus() }
        updateStatus()
        content.onHistory = { [weak self] in
            guard let self else { return }
            refreshHistory(show: true)
        }
        content.onReopenLast = { [weak self] in
            guard let self else { return }
            Task {
                do {
                    let page = try await persistence.searchHistory("", excluding: terminal.logicalIdentity, limit:1)
                    if let first = page.results.first { activateArchive(first.session.id) }
                } catch { content.showSessionError(error.localizedDescription) }
            }
        }
        content.onSessionMenuTracking = { [weak self] tracking in
            guard let self else { return }
            if tracking { removeDismissalMonitors() }
            else if popover.isShown { installDismissalMonitors() }
        }
        content.onHistoryStar = { [weak self] id, starred in
            guard let self else { return }
            Task {
                do { try await persistence.setStar(id, starred: starred, requireArchive: true) }
                catch { content.showSessionError(error.localizedDescription) }
                refreshHistory()
            }
        }
        content.onDeleteArchive = { [weak self] id in
            guard let self else { return }
            mutateHistory { try await self.persistence.deleteArchive(id) }
        }
        content.onRestoreArchive = { [weak self] id in
            self?.mutateHistory { [weak self] in try await self?.persistence.restoreArchive(id) }
        }
        content.onPurgeArchive = { [weak self] id in
            self?.mutateHistory { [weak self] in try await self?.persistence.purgeArchive(id) }
        }
        content.onPurgeRecentlyDeleted = { [weak self] in
            self?.mutateHistory { [weak self] in try await self?.persistence.purgeRecentlyDeleted() }
        }
        content.onDeleteAllArchives = { [weak self] recoverable in
            self?.mutateHistory { [weak self] in try await self?.persistence.deleteAllArchives(recoverable: recoverable) }
        }
        content.onSearch = { [weak self] _ in self?.requestSearch() }
        content.onMoreHistory = { [weak self] in self?.loadMoreHistory() }
        content.onDetails = { [weak self] id in self?.inspectArchive(id) }
        content.onLeaveDetails = { [weak self] in self?.endDetailsInspection() }
        terminal.onDetailsPresentation = { [weak self] in self?.updateDetailsPresentation() }
        content.onExportTracking = { [weak self] tracking in
            guard let self else { return }
            if tracking { removeDismissalMonitors() } else if popover.isShown { installDismissalMonitors() }
        }
        content.onSelectArchive = { [weak self] id in self?.activateArchive(id) }
        terminal.onHistoryChanged = { [weak self] in self?.refreshHistory() }
        terminal.onNotice = { [weak self] text in self?.content.showNotice(text) }
        refreshHistory()
        content.onNewSession = { [weak self] in self?.newSession() }
        terminal.onError = { [weak self] error in self?.content.showSessionError(error) }
        terminal.onReplacementState = { [weak self] replacing in
            guard let self else { return }
            content.showReplacementState(replacing)
            if !replacing {
                content.showSessionError(terminal.lastError)
                if terminal.lastError == nil, let notice = terminal.lastNotice { content.showNotice(notice) }
            }
        }
        content.onQuit = { [weak self] in self?.requestQuitFromPopup() }
        content.onShortcut = { [weak self] shortcut in self?.changeShortcut(shortcut) }
        // While recording, the hot key must not fire, or pressing the current
        // shortcut would close the popup instead of being recorded.
        content.onShortcutRecording = { [weak self] recording in
            guard let self else { return }
            if recording { shortcuts.stop() }
            else if !shortcuts.isRegistered {
                do { try shortcuts.start(); content.showShortcut(shortcuts.current) }
                catch { content.showShortcut(shortcuts.current, error: error.localizedDescription) }
            }
        }
        registrar.onPress = { [weak self] in self?.togglePopup() }
        do {
            try shortcuts.start()
            content.showShortcut(shortcuts.current)
        } catch {
            // The icon always stays usable when the saved shortcut is occupied.
            content.showShortcut(shortcuts.current, error: error.localizedDescription)
        }
    }

    @objc public func openFromIcon() { showPopup() }

    private func installMainMenu() {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "Menu Bar Terminal")
        let updates = appMenu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdatesNow), keyEquivalent: "")
        updates.target = self
        updates.isHidden = checkForUpdates == nil
        checkForUpdatesMenuItem = updates
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Menu Bar Terminal", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        menu.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        // Nil targets let AppKit route these shortcuts to the focused responder,
        // including SwiftTerm's paste action and its bracketed-paste support.
        for (title, action, key) in [("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")] {
            edit.addItem(withTitle: title, action: NSSelectorFromString(action), keyEquivalent: key)
        }
        editItem.submenu = edit
        menu.addItem(editItem)
        NSApp.mainMenu = menu
    }

    /// Closes the popup first so the updater's window is not hidden behind it.
    @objc public func checkForUpdatesNow() {
        guard let checkForUpdates else { return }
        if popover.isShown { closePopup(restoringFocus: false) }
        NSApp.activate(ignoringOtherApps: true)
        checkForUpdates()
    }

    @objc public func togglePopup() {
        lifecycleLog.notice("Toggle received active=\(NSApp.isActive) shown=\(self.popover.isShown) pending=\(self.pendingShow)")
        // Repeated input while macOS is preparing the anchor must not cancel opening.
        if pendingShow || content.isExporting { return }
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
        if popover.isShown {
            content.view.window?.makeKeyAndOrderFront(nil)
            content.focusInitialControl()
        }
    }

    private func schedulePresentation() {
        guard pendingShow, presentationTask == nil else { return }
        presentationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            if content.isShowingHistory { refreshHistory() }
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
        _ = NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps, .activateAllWindows])
        content.view.window?.makeKeyAndOrderFront(nil)
        content.attachTerminal()
        content.focusInitialControl()
        installDismissalMonitors()
        return true
    }

    private func cancelPresentation() {
        pendingShow = false
        presentationTask?.cancel()
        presentationTask = nil
    }

    public func closePopup(restoringFocus: Bool) {
        historyPresentationRequested = false
        content.cancelConfirmation()
        content.cancelHistoryActions()
        endDetailsInspection()
        cancelPresentation()
        restoreFocusOnClose = restoringFocus
        popover.performClose(nil)
    }

    public func popoverDidClose(_ notification: Notification) {
        endDetailsInspection()
        content.cancelHistoryActions()
        removeDismissalMonitors()
        if !quitting { terminal.saveOnHide() }
        content.detachTerminal()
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
            // Keep the previous shortcut working if the new one is rejected.
            if !shortcuts.isRegistered { try? shortcuts.start() }
            content.showShortcut(shortcuts.current, error: error.localizedDescription)
        }
        content.focusInitialControl()
    }

    private var outsideMonitor: Any?
    private var localMonitor: Any?

    private func installDismissalMonitors() {
        removeDismissalMonitors()
        guard !content.isExporting else { return }
        outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.content.isPinned else { return }
                self.closePopup(restoringFocus: false)
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            MainActor.assumeIsolated {
                guard let self, !self.content.isPinned else { return }
                if event.window !== self.content.view.window && event.window !== self.statusItem?.button?.window {
                    self.closePopup(restoringFocus: false)
                }
            }
            return event
        }
    }

    private func removeDismissalMonitors() {
        if let outsideMonitor { NSEvent.removeMonitor(outsideMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        outsideMonitor = nil
        localMonitor = nil
    }

    public func requestQuitFromPopup() {
        guard !quitting, !decidingQuit, !decidingReplacement, !content.isConfirming, !terminal.isReplacing, !terminal.isSavingTransition else { return }
        let identity = terminal.session.identity
        guard terminal.session.needsQuitConfirmation || terminal.session.needsQuitConfirmation else {
            NSApp.terminate(nil)
            return
        }
        content.showConfirmation(title: "Quit and stop terminal work?",
            detail: "The current command and attached work will be terminated. Only output through the last completed command will be saved. Explicitly detached work can continue.",
            action: "Quit and Stop Work") { [weak self] approved in
                guard let self, approved, terminal.session.identity == identity, !quitting else { return }
                // Finish asynchronous PTY teardown before asking AppKit to exit.
                // A nested termination loop can otherwise defer descriptor cleanup.
                beginQuit { [weak self] success in
                    guard let self else { return }
                    if let terminationReply { terminationReply(success) }
                    else if success { NSApp.terminate(nil) }
                }
        }
    }

    private var historyRefreshGeneration = 0
    private var historyPresentationRequested = false
    private func mutateHistory(_ operation: @escaping @MainActor () async throws -> Void) {
        guard !content.isHistoryBusy, !terminal.isReplacing else { return }
        content.setHistoryBusy(true)
        Task {
            do { try await operation() }
            catch { content.showSessionError(error.localizedDescription) }
            content.setHistoryBusy(false)
            refreshHistory()
        }
    }
    private var searchTask: Task<Void,Never>?
    private var loadingMoreHistory = false
    private var inspectingID: UUID?
    private var inspectionGeneration = 0
    private var isLoadingDetails = false
    private func requestSearch() {
        searchTask?.cancel()
        historyRefreshGeneration += 1
        searchTask = Task { [weak self] in
            do { try await Task.sleep(for:.milliseconds(150)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            refreshHistory(reset:true)
        }
    }
    public func refreshHistory(show: Bool = false, reset: Bool = false) {
        if show { historyPresentationRequested = true }
        historyRefreshGeneration += 1
        let generation = historyRefreshGeneration, query = content.historyQuery
        let desired = reset ? 40 : max(40,content.historyItems.count)
        Task {
            do {
                let identity = terminal.logicalIdentity
                var results: [HistoryResult] = [], more = true
                while results.count < desired && more {
                    let page = try await persistence.searchHistory(query,excluding:identity,offset:results.count,limit:min(40,desired-results.count))
                    guard generation == historyRefreshGeneration, query == content.historyQuery, terminal.logicalIdentity == identity else { return }
                    results += page.results; more = page.hasMore
                }
                let availability = try await persistence.historyAvailability(excluding:identity)
                let recovery = try await persistence.recoveryMetadata(excluding:identity)
                guard generation == historyRefreshGeneration, query == content.historyQuery, terminal.logicalIdentity == identity else { return }
                content.historyAvailability = (any:availability.0,unstarred:availability.1)
                content.updateSearchPage(HistoryPage(results:results,hasMore:more),append:false,recentlyDeleted:recovery)
                if historyPresentationRequested {
                    historyPresentationRequested = false; content.showHistory()
                }
            } catch {
                guard generation == historyRefreshGeneration, query == content.historyQuery else { return }
                content.showSessionError(error.localizedDescription)
            }
        }
    }
    private func loadMoreHistory() {
        guard !loadingMoreHistory, content.hasMoreHistory else { return }
        loadingMoreHistory = true
        let generation = historyRefreshGeneration, query = content.historyQuery, identity = terminal.logicalIdentity
        let offset = content.historyItems.count
        Task {
            defer { loadingMoreHistory = false }
            do {
                let page = try await persistence.searchHistory(query,excluding:identity,offset:offset)
                guard generation == historyRefreshGeneration, query == content.historyQuery, identity == terminal.logicalIdentity else { return }
                content.updateSearchPage(page,append:true)
            } catch {
                guard generation == historyRefreshGeneration, query == content.historyQuery else { return }
                content.showSessionError(error.localizedDescription)
            }
        }
    }
    public func inspectArchive(_ id: UUID) {
        guard !isLoadingDetails, inspectingID == nil, content.isShowingHistory, popover.isShown else { return }
        isLoadingDetails = true
        inspectionGeneration += 1
        let generation = inspectionGeneration
        Task {
            defer { isLoadingDetails = false }
            do {
                let (value,snapshot) = try await persistence.inspectArchive(id)
                guard generation == inspectionGeneration, content.isShowingHistory, popover.isShown else {
                    await persistence.endInspection(id); return
                }
                inspectingID = id; content.showDetails(value,snapshot:snapshot)
                updateDetailsPresentation()
            } catch { content.showSessionError(error.localizedDescription) }
        }
    }
    private func updateDetailsPresentation() {
        content.updateDetailsCountdown()
        terminal.detailsPresentationDate = content.isShowingDetails ? Date().addingTimeInterval(1) : nil
    }
    private func endDetailsInspection() {
        inspectionGeneration += 1
        terminal.detailsPresentationDate = nil
        if let id = inspectingID {
            inspectingID = nil
            Task { await persistence.endInspection(id); refreshHistory() }
        }
    }

    public func activateArchive(_ id: UUID) {
        guard !loadingArchive, !quitting, !content.isConfirming,
              !terminal.isReplacing, !terminal.isSavingTransition, id != terminal.logicalIdentity else { return }
        loadingArchive = true
        let identity = terminal.session.identity
        Task {
            defer { loadingArchive = false }
            do {
                // No source mutation until the chosen file and its codec are validated.
                let target = try await persistence.loadArchive(id)
                guard terminal.session.identity == identity, !quitting,
                      !terminal.isReplacing, !terminal.isSavingTransition else { return }
                offerArchive(target, identity: identity)
            } catch {
                if inspectingID == id { content.leaveDetails() }
                content.showSessionError("Could not open saved session: " + error.localizedDescription)
            }
        }
    }

    private func offerArchive(_ target: (SavedSession, RenderedSnapshot), identity: UUID) {
        let session = terminal.session
        session.refreshActivity()
        guard session.identity == identity, !quitting else { return }
        let activity = session.activity
        let command = session.currentCommand
        let completions = persistence.capturedCompletions
        if session.needsQuitConfirmation {
            let detail = session.activity == .idle && session.promptInputEmpty == false
                ? "The current session, unfinished input, and cursor will be archived before opening the selected session. No draft will be executed."
                : terminal.hasCompletedState
                ? "Attached work will stop and unsubmitted input will be discarded. Only the last successfully saved completed-command state will be archived. The current task, its metadata, partial output, and shutdown output will be discarded. Explicitly detached work can continue."
                : "Attached work will stop and unsubmitted input will be discarded. Nothing from this session will be archived because no command has completed. Its command, metadata, partial output, and shutdown output will be discarded. Explicitly detached work can continue."
            content.showConfirmation(title: "Open saved session?", detail: detail, action: "Open session") { [weak self] approved in
                guard let self else { return }
                guard approved, session.identity == identity, !quitting else { return }
                session.refreshActivity()
                if session.activity != activity || session.currentCommand != command || persistence.capturedCompletions != completions {
                    offerArchive(target, identity: identity)
                } else { commitArchive(target, identity: identity, requiresIdle: false) }
            }
        } else { commitArchive(target, identity: identity, requiresIdle: true) }
    }

    private func commitArchive(_ target: (SavedSession, RenderedSnapshot), identity: UUID, requiresIdle: Bool) {
        let activity = terminal.session.activity
        let command = terminal.session.currentCommand
        let completions = persistence.capturedCompletions
        Task {
            do {
                let used = terminal.hasCompletedState
                try await terminal.switchArchive(to: target, expectedIdentity: identity, requiresIdle: requiresIdle,
                    expectedActivity: activity, expectedCommand: command, expectedCompletions: completions)
                content.showTerminal()
                if terminal.lastError == nil && terminal.lastNotice == nil && used {
                    content.showNotice("The previous session was archived before opening this session.")
                }
            } catch {
                if content.isShowingDetails { content.leaveDetails() }
                content.showSessionError("Could not switch sessions: " + error.localizedDescription)
            }
        }
    }

    public func newSession() {
        guard !quitting, !decidingQuit, !decidingReplacement, !content.isConfirming, !terminal.isReplacing, !terminal.isSavingTransition else { return }
        decidingReplacement = true
        defer { decidingReplacement = false }
        let session = terminal.session
        let identity = session.identity
        let needsConfirmation = session.needsQuitConfirmation || session.needsQuitConfirmation
        if needsConfirmation {
            if let confirmNewSession {
                let approved = confirmNewSession()
                session.refreshActivity()
                guard approved, session.identity == identity, !quitting else {
                    if popover.isShown { content.focusInitialControl() }
                    return
                }
            } else {
                content.showConfirmation(title: "Start a new session?",
                    detail: terminal.hasCompletedState
                        ? "Attached work will stop and any unsubmitted command will be discarded. Only the last successfully saved completed-command state or retained history will be archived. The current task and its unfinished output will not be saved. Explicitly detached work can continue."
                        : "Attached work will stop and any unsubmitted command will be discarded. Nothing from this session will be archived because no command has completed. Its partial output will be discarded. Explicitly detached work can continue.",
                    action: "Stop Work and Start New Session") { [weak self] approved in
                        guard let self else { return }
                        session.refreshActivity()
                        guard approved, session.identity == identity, !quitting, !terminal.isReplacing, !terminal.isSavingTransition else { return }
                        terminal.replaceSession()
                }
                return
            }
        }
        guard session.identity == identity, !quitting else { return }
        terminal.replaceSession()
    }

    public func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if quitting { return terminal.session.pid == 0 && terminal.session.isShutdownComplete && !terminal.isSavingTransition ? .terminateNow : .terminateLater }
        guard !decidingQuit, !decidingReplacement, !terminal.isReplacing, !terminal.isSavingTransition else { return .terminateCancel }
        content.cancelConfirmation()
        decidingQuit = true
        defer { decidingQuit = false }
        let session = terminal.session
        let identity = session.identity
        let needsConfirmation = session.needsQuitConfirmation || session.needsQuitConfirmation
        if needsConfirmation {
            let approved: Bool
            if let confirmQuit { approved = confirmQuit() }
            else {
                NSApp.activate(ignoringOtherApps: true)
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = "Quit and stop terminal work?"
                alert.informativeText = "The current command and attached work will be terminated. Only output through the last completed command will be saved. Explicitly detached work can continue."
                alert.addButton(withTitle: "Cancel")
                alert.addButton(withTitle: "Quit and Stop Work")
                // App-modal presentation sets its own level, below NSPopover's.
                // Temporarily lower the popup so the alert stays above it.
                let popupWindow = popover.isShown ? content.view.window : nil
                let popupLevel = popupWindow?.level
                popupWindow?.level = .normal
                removeDismissalMonitors()
                approved = alert.runModal() == .alertSecondButtonReturn
                if let popupLevel { popupWindow?.level = popupLevel }
                if popover.isShown {
                    installDismissalMonitors()
                    if !approved { content.focusInitialControl() }
                }
            }
            guard approved, session.identity == identity else { return .terminateCancel }
        }
        // Commit on the same main-queue turn as approval, before an exit callback
        // can replace this identity. applicationWillTerminate may call stop again.
        beginQuit { [weak self] success in
            guard let self else { return }
            if let terminationReply { terminationReply(success) }
            else { sender.reply(toApplicationShouldTerminate: success) }
        }
        return .terminateLater
    }

    private func beginQuit(reply: @escaping @MainActor (Bool) -> Void) {
        quitting = true
        Task {
            do { try await terminal.prepareQuit() }
            catch { quitting = false; showSaveError(error.localizedDescription); reply(false); return }
            terminal.stop {
                DispatchQueue.main.async { reply(true) }
            }
        }
    }

    public func applicationWillTerminate(_ notification: Notification) { stop() }

    public func stop() {
        content.cancelConfirmation()
        terminal.stop()
        removeDismissalMonitors()
        shortcuts.stop()
        cancelPresentation()
        NotificationCenter.default.removeObserver(self)
        popover.close()
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
        didStart = false
    }
}
