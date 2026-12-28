import AppKit
import SwiftTerm
import TerminalCore

/// SwiftTerm is confined to this adapter. The parser survives detachment; hidden
/// output never calls TerminalView.feed or any rendering delegate methods.
@MainActor public final class TerminalAdapter: NSObject, @preconcurrency TerminalDelegate, @preconcurrency TerminalViewDelegate {
    public let session = TerminalSession()
    public private(set) var terminalView: TerminalView!
    public private(set) var isAttached = false
    public private(set) var renderedBatches = 0
    public private(set) var lastError: String?
    private var terminal: Terminal!
    private var stopped = false
    private var pendingSnapshot: RenderedSnapshot?
    private var restoreIdentity: UUID?
    public enum RestoreError: Error { case shellAlreadyStarted }
    /// Restore only into a fresh owner, before any shell output or input.
    public func restoreSnapshot(_ snapshot: RenderedSnapshot) throws {
        guard session.pid == 0, session.isShutdownComplete, session.identity == restoreIdentity, !stopped else { throw RestoreError.shellAlreadyStarted }
        pendingSnapshot = snapshot
        if isAttached { applyPendingSnapshot() }
    }
    private func applyPendingSnapshot() {
        if let pendingSnapshot {
            pendingSnapshot.install(in: terminalView)
            self.pendingSnapshot = nil
        }
    }
    public private(set) var isReplacing = false
    public var onReplacementState: ((Bool) -> Void)?
    /// Injection point for native launch-failure checks.
    public var launchSession: (() throws -> Void)?
    private weak var container: NSView?
    public var onError: ((String) -> Void)?
    public static let scrollbackLimit = 2_000
    public var persistence: SessionPersistence? {
        didSet {
            persistence?.onRetentionChanged = { [weak self] in self?.rescheduleDeadlines() }
            persistence?.onArchivesRemoved = { [weak self] in self?.onHistoryChanged?() }
            rescheduleDeadlines()
        }
    }
    public let deadlineScheduler = DeadlineScheduler()
    public var detailsPresentationDate: Date? { didSet { rescheduleDeadlines() } }
    public var onDetailsPresentation: (() -> Void)?
    private var deadlineGeneration = 0
    private func rescheduleDeadlines() {
        deadlineGeneration += 1
        let generation = deadlineGeneration
        deadlineScheduler.cancel()
        guard !stopped else { return }
        Task { [weak self] in
            guard let self else { return }
            do {
                let next = try await persistence?.reconcileRetention()
                guard !stopped, generation == deadlineGeneration else { return }
                deadlineScheduler.schedule(draftDelay: draftDue.map { $0.time - draftNow() }, archiveDate: [next, detailsPresentationDate].compactMap { $0 }.min())
            } catch { persistence?.onError?(error.localizedDescription) }
        }
    }
    public private(set) var starred = false
    private var changingStar = false
    public var isChangingStar: Bool { changingStar }
    public func setStar(_ value: Bool) async throws {
        guard !changingStar, !isReplacing, !savingTransition, !stopped else { throw CocoaError(.userCancelled) }
        changingStar = true; onStatusChanged?()
        let id = logicalIdentity
        defer { changingStar = false; onStatusChanged?() }
        try await persistence?.setStar(id, starred: value)
        if logicalIdentity == id { starred = value }
        onHistoryChanged?()
    }
    public func closeWithoutSaving() async throws {
        guard !starred, !changingStar, !isReplacing, !savingTransition, !stopped else { throw CocoaError(.userCancelled) }
        let id = logicalIdentity
        savingTransition = true; isReplacing = true; onReplacementState?(true)
        do {
            try await persistence?.discardSession(id)
            cancelDraftDeadline()
            await withCheckedContinuation { continuation in session.stop { continuation.resume() } }
            await persistence?.releaseArchive(id)
            rebuildAndStart()
            savingTransition = false; isReplacing = false; onReplacementState?(false)
        } catch {
            savingTransition = false; isReplacing = false; onReplacementState?(false); throw error
        }
    }
    private var archiveIdentity: UUID?
    private var reopened: SavedSession?
    private var reopenedSnapshot: RenderedSnapshot?
    private var startupDirectory = NSHomeDirectory()
    private var hiddenDismissalRequested = false
    private var draftToRestore: EditableDraft?
    private let draftNow: () -> TimeInterval
    private var draftDue: (identity: UUID, generation: UUID, time: TimeInterval)?
    private var wakeObserver: NSObjectProtocol?
    private func cancelDraftDeadline() {
        guard draftDue != nil else { return }
        draftDue = nil; rescheduleDeadlines()
    }
    private func scheduleDraftDeadline() {
        guard draftDue == nil, session.pid > 0, dismissalPhase == .ready else { return }
        draftDue = (session.identity, dismissalGeneration, draftNow() + 300)
        rescheduleDeadlines()
    }
    /// Also used after wake; an injectable monotonic clock makes boundaries testable.
    public func reconcileDraftDeadline() {
        guard let due = draftDue else { return }
        session.refreshActivity()
        guard session.identity == due.identity, dismissalGeneration == due.generation,
              !terminalVisible, !keepIdle, session.activity == .idle,
              session.promptInputEmpty == false, !stopped else { cancelDraftDeadline(); return }
        guard draftNow() >= due.time else { return }
        cancelDraftDeadline()
        beginDismissal(includingDraft: true)
    }
    public var logicalIdentity: UUID { archiveIdentity ?? session.identity }
    public var hasCompletedState: Bool { dismissalPhase != .closed && (session.lastCommand != nil || reopened?.archiveEligible == true) }
    public var onHistoryChanged: (() -> Void)?
    public private(set) var lastNotice: String?
    public var onNotice: ((String) -> Void)?
    private var pendingReplacementAfterExit = false
    private var savingTransition = false
    private var completingBeforeQuit = false
    private var savingHide = false
    public var isSavingTransition: Bool { savingTransition }
    private func saveCurrent(archived: Bool = false, draft: EditableDraft? = nil) {
        guard let persistence, hasCompletedState || draft?.text.isEmpty == false else { return }
        let id = logicalIdentity
        // An unused reopened prompt cannot erase the original retained output.
        if session.lastCommand == nil, let reopened, let snapshot = reopenedSnapshot {
            persistence.checkpointSaved(reopened, snapshot: snapshot, archived: archived, draft: draft)
            return
        }
        persistence.checkpoint(id: id, snapshot: captureSnapshot(), record: session.lastCommand,
                               directory: session.currentDirectory, archived: archived, draft: draft)
    }
    public enum DismissalPhase { case ready, saving, closing, closed }
    public private(set) var dismissalPhase: DismissalPhase = .ready
    public private(set) var terminalVisible = false
    public private(set) var unreadResult: Int32?
    public var keepIdle = false { didSet {
        if keepIdle { cancelDraftDeadline() }
        else if oldValue && !terminalVisible && session.activity == .idle && session.promptInputEmpty == false {
            scheduleDraftDeadline()
        }
        onStatusChanged?()
    } }
    public var onStatusChanged: (() -> Void)?
    public var onDismissalError: ((UUID, String) -> Void)?
    public private(set) var failedDismissal: UUID?
    private var dismissalGeneration = UUID()
    public var statusText: String {
        let waiting = session.isAwaitingInput ? "Waiting for your input" : nil
        let result = unreadResult.map { $0 == 0 ? "Completed, unread" : "Failed, unread" }
        let completed = session.activity == .idle ? session.lastCommand.map { $0.exitStatus == 0 ? "Completed successfully" : "Command failed" } : nil
        return [waiting ?? result ?? completed ?? session.activityExplanation, keepIdle ? "Keep idle" : nil,
                session.currentDirectory.isEmpty ? nil : session.currentDirectory].compactMap { $0 }.joined(separator: " · ")
    }
    public func openTerminal() {
        terminalVisible = true
        hiddenDismissalRequested = false
        cancelDraftDeadline()
        dismissalGeneration = UUID()
        unreadResult = nil
        if dismissalPhase == .closed { dismissalPhase = .ready; rebuildAndStart() }
        else if dismissalPhase != .closing { start() }
        onStatusChanged?()
    }
    public func hideTerminalView() { terminalVisible = false }
    public func saveOnHide() {
        terminalVisible = false
        hiddenDismissalRequested = true
        session.refreshActivity()
        guard dismissalPhase == .ready, session.activity == .idle,
              !keepIdle, session.pid > 0, !pendingReplacementAfterExit,
              !savingTransition, !savingHide, !stopped else { return }
        if session.promptInputEmpty == false {
            scheduleDraftDeadline()
        } else if session.promptInputEmpty == true && unreadResult == nil {
            beginDismissal(includingDraft: false)
        }
    }
    private func beginDismissal(includingDraft: Bool) {
        guard dismissalPhase == .ready, !savingHide, !savingTransition, !stopped else { return }
        let identity = session.identity
        let generation = UUID(); dismissalGeneration = generation
        dismissalPhase = .saving; savingHide = true
        Task {
            defer { savingHide = false }
            do {
                try await session.synchronizeCompletedOutput()
                // Freeze user input only for draft capture and commit. Opening still
                // invalidates this generation and cancels retirement.
                if includingDraft { savingTransition = true }
                let draft = includingDraft ? try await session.captureDraft() : nil
                session.drainAvailableOutput()
                session.refreshActivity()
                guard session.identity == identity, dismissalGeneration == generation,
                      !terminalVisible, !keepIdle, session.activity == .idle,
                      session.promptInputEmpty != nil, !stopped else {
                    savingTransition = false; dismissalPhase = .ready; return
                }
                let savedDraft = draft?.text.isEmpty == false ? draft : nil
                saveCurrent(draft: savedDraft)
                try await persistence?.flush()
                session.refreshActivity()
                guard session.identity == identity, dismissalGeneration == generation,
                      !terminalVisible, !keepIdle, session.activity == .idle,
                      includingDraft || session.promptInputEmpty == true, !stopped else {
                    savingTransition = false; dismissalPhase = .ready; return
                }
                savingTransition = true
                if hasCompletedState || savedDraft != nil { try await persistence?.archive(logicalIdentity) }
                else { try await persistence?.discardUnusedCheckpoint(logicalIdentity) }
                savingTransition = false
                session.refreshActivity()
                guard session.identity == identity, dismissalGeneration == generation,
                      !terminalVisible, !keepIdle, session.activity == .idle,
                      session.promptInputEmpty != nil, !stopped else {
                    dismissalPhase = .ready; return
                }
                await retireDismissedSession()
            } catch {
                savingTransition = false; dismissalPhase = .ready
                guard session.identity == identity, dismissalGeneration == generation, !stopped else { return }
                failedDismissal = identity
                onDismissalError?(identity, error.localizedDescription)
            }
        }
    }
    private func retireDismissedSession() async {
        cancelDraftDeadline()
        dismissalPhase = .closing; savingTransition = true
        await withCheckedContinuation { continuation in session.stop { continuation.resume() } }
        await persistence?.releaseArchive(logicalIdentity)
        savingTransition = false; dismissalPhase = .closed; failedDismissal = nil
        starred = false
        archiveIdentity = UUID(); reopened = nil; reopenedSnapshot = nil
        keepIdle = false; onHistoryChanged?(); onStatusChanged?()
        if terminalVisible && !stopped { dismissalPhase = .ready; rebuildAndStart() }
        else if !stopped && container == nil { releaseRetiredTerminal() }
    }
    /// The retired shell's output is archived, and opening again always rebuilds,
    /// so drop its scrollback, view and glyph caches now instead of holding them
    /// while hidden, and hand the freed pages back to the system.
    private func releaseRetiredTerminal() {
        makeTerminal()
        malloc_zone_pressure_relief(nil, 0)
    }
    public enum DismissalChoice { case keepIdle, stableSave, discard }
    public func resolveDismissalFailure(_ choice: DismissalChoice, identity: UUID) async {
        guard identity == session.identity, failedDismissal == identity, !stopped else { return }
        if choice == .keepIdle {
            failedDismissal = nil; keepIdle = true; return
        }
        savingTransition = true
        do {
            if choice == .stableSave { try await persistence?.archiveStable(logicalIdentity) }
            else { await persistence?.abandonPending() }
            guard identity == session.identity else { savingTransition = false; return }
            await retireDismissedSession()
        } catch {
            savingTransition = false
            onDismissalError?(identity, error.localizedDescription)
        }
    }
    public func retrySave() {
        persistence?.retry()
        if pendingReplacementAfterExit { finishExitedSession() }
    }
    public func prepareQuit() async throws {
        savingTransition = true; completingBeforeQuit = true
        do {
            try await session.synchronizeCompletedOutput()
            completingBeforeQuit = false
            session.refreshActivity()
            if session.activity == .idle && session.pid > 0 { saveCurrent() }
            try await persistence?.flush()
            if !hasCompletedState { try await persistence?.discardUnusedCheckpoint(logicalIdentity) }
            // Remain frozen until stop completes; a second quit cannot bypass saving.
        } catch {
            savingTransition = false; completingBeforeQuit = false
            throw error
        }
    }
    private func finishExitedSession() {
        guard !savingTransition else { return }
        savingTransition = true
        Task {
            do {
                try await persistence?.flush()
                if !hasCompletedState { try await persistence?.discardUnusedCheckpoint(logicalIdentity) }
                await persistence?.releaseArchive(logicalIdentity)
                pendingReplacementAfterExit = false
                if !stopped { rebuildAndStart() }
                isReplacing = false; savingTransition = false; onReplacementState?(false)
            } catch {
                savingTransition = false; isReplacing = false
                onReplacementState?(false)
            }
        }
    }

    public override convenience init() { self.init(draftNow: nil) }
    public init(draftNow: (() -> TimeInterval)?) {
        let epoch = ContinuousClock.now
        self.draftNow = draftNow ?? {
            let duration = epoch.duration(to: ContinuousClock.now).components
            return Double(duration.seconds) + Double(duration.attoseconds) / 1e18
        }
        super.init()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification,
            object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.reconcileDraftDeadline(); self?.onDetailsPresentation?(); self?.rescheduleDeadlines() }
            }
        deadlineScheduler.onFire = { [weak self] in
            self?.reconcileDraftDeadline(); self?.onDetailsPresentation?(); self?.rescheduleDeadlines()
        }
        makeTerminal()
        session.onActivity = { [weak self] in
            guard let self else { return }
            if session.activity != .idle || session.promptInputEmpty == nil || session.promptInputEmpty == true {
                cancelDraftDeadline()
            } else if hiddenDismissalRequested && !terminalVisible && !keepIdle && !savingTransition && !savingHide {
                scheduleDraftDeadline()
            }
            onStatusChanged?()
        }
        session.onOutput = { [weak self] bytes in
            guard let self else { return }
            if isAttached {
                terminalView.feed(byteArray: bytes[...])
                renderedBatches += 1
            } else {
                terminal.feed(buffer: bytes[...])
            }
        }
        session.promptContext = { [weak self] in self?.promptContext() }
        session.onExit = { [weak self] _ in
            guard let self, !stopped, !savingTransition else { return }
            guard !isReplacing else { return }
            cancelDraftDeadline()
            archiveIdentity = logicalIdentity
            saveCurrent(archived: true)
            pendingReplacementAfterExit = true
            isReplacing = true; onReplacementState?(true)
            finishExitedSession()
        }
        session.onBackgroundWorkCompleted = { [weak self] in
            guard let self, !stopped, !savingTransition, !isReplacing, !pendingReplacementAfterExit else { return }
            if !terminalVisible { unreadResult = session.lastCommand?.exitStatus }
            onStatusChanged?()
            persistence?.checkpoint(id: logicalIdentity,
                snapshot: .capture(terminalView, atIdlePrompt: false), record: session.lastCommand,
                directory: session.currentDirectory)
        }
        session.onCommandCompleted = { [weak self] record in
            guard let self, !stopped, (!savingTransition || completingBeforeQuit), (!isReplacing || completingBeforeQuit), !pendingReplacementAfterExit else { return }
            if !terminalVisible { unreadResult = record.exitStatus }
            onStatusChanged?()
            persistence?.checkpoint(id: logicalIdentity,
                snapshot: .capture(terminalView, atIdlePrompt: true), record: record, directory: record.directory)
        }
    }

    private func promptContext() -> PromptContext? {
        guard !terminal.isCurrentBufferAlternate else { return nil }
        let row = terminal.renderedSnapshotCursorRow
        func text(_ row: Int, upTo column: Int = -1) -> String {
            guard row >= 0, let line = terminal.bufferLine(atRow: row) else { return "" }
            return line.translateToString(trimRight: true, endCol: column).replacingOccurrences(of: "\0", with: " ")
        }
        return PromptContext(cursorLine: text(row, upTo: terminal.buffer.x), previousLine: text(row - 1))
    }

    private func makeTerminal() {
        restoreIdentity = session.identity
        // AppKit's focus bookkeeping can keep a detached view alive for a while
        // (seen with the first view a popover showed), and that view pins its
        // terminal. Empty the outgoing scrollback so it cannot hold megabytes.
        if !isAttached, let outgoing = terminal { outgoing.resetToInitialState() }
        let options = TerminalOptions(cols: 80, rows: 24, scrollback: Self.scrollbackLimit,
                                      enableSixelReported: false, kittyImageCacheLimitBytes: 0)
        terminal = Terminal(delegate: self, options: options)
        terminalView = TerminalView(frame: NSRect(x: 0, y: 0, width: 720, height: 400),
                                    font: .monospacedSystemFont(ofSize: 13, weight: .regular), options: options)
        terminalView.terminal = terminal
        // Bind selection to the persistent parser before any shell output arrives.
        terminalView.selection = SelectionService(terminal: terminal)
        terminalView.resetFontSize()
        terminalView.terminalDelegate = self
        terminalView.setAccessibilityLabel("Interactive zsh terminal")
        applyNativeColors()
    }

    /// Default text and background follow the system appearance, so the
    /// terminal matches the popup in both light and dark mode.
    public func applyNativeColors() {
        let appearance = terminalView.window != nil ? terminalView.effectiveAppearance
            : (terminalView.superview?.effectiveAppearance ?? NSApp.effectiveAppearance)
        appearance.performAsCurrentDrawingAppearance {
            terminalView.nativeForegroundColor = NSColor.textColor.usingColorSpace(.sRGB) ?? .textColor
            terminalView.nativeBackgroundColor = NSColor.textBackgroundColor.usingColorSpace(.sRGB) ?? .textBackgroundColor
            terminalView.caretColor = NSColor.controlAccentColor.usingColorSpace(.sRGB) ?? .controlAccentColor
        }
        terminalView.needsDisplay = true
    }

    public func start() {
        guard !stopped, session.pid == 0 else { return }
        applyPendingSnapshot()
        do {
            if let launchSession { try launchSession() }
            else { try session.start(directory: startupDirectory, cols: terminal.cols, rows: terminal.rows, draft: draftToRestore) }
            draftToRestore = nil
            lastError = nil
        } catch {
            let message = "Could not start zsh: \(error.localizedDescription)"
            lastError = message
            onError?(message)
        }
    }

    /// Both explicit replacement and shell exit rebuild through this owner.
    private func rebuildAndStart() {
        cancelDraftDeadline(); draftToRestore = nil
        dismissalPhase = .ready
        keepIdle = false; starred = false; unreadResult = nil; failedDismissal = nil
        archiveIdentity = nil; reopened = nil; reopenedSnapshot = nil; startupDirectory = NSHomeDirectory()
        onHistoryChanged?()
        let host = container
        detach()
        makeTerminal()
        if let host { attach(to: host) }
        start()
        if host != nil { focus() }
    }

    public func replaceSession() {
        if dismissalPhase == .closed { openTerminal(); return }
        guard !stopped, !changingStar, !isReplacing, !savingTransition else { return }
        if pendingReplacementAfterExit { retrySave(); return }
        // Freeze immediately, so repeated clicks cannot schedule a second switch.
        isReplacing = true; savingTransition = true; completingBeforeQuit = true
        onReplacementState?(true)
        let identity = session.identity
        Task {
            do { try await completeSwitch(to: nil, expectedIdentity: identity, requiresIdle: false) }
            catch { persistence?.onError?(error.localizedDescription) }
        }
    }

    /// Commit the completed source before teardown; shutdown bytes never enter its archive.
    public func switchArchive(to target: (SavedSession, RenderedSnapshot)?,
                              expectedIdentity: UUID, requiresIdle: Bool = false,
                              expectedActivity: ShellActivity? = nil, expectedCommand: String? = nil,
                              expectedCompletions: Int? = nil) async throws {
        guard !stopped, !changingStar, !isReplacing, !savingTransition, session.identity == expectedIdentity else { return }
        session.refreshActivity()
        if requiresIdle && (session.activity != .idle || session.promptInputEmpty == nil) { throw CocoaError(.userCancelled) }
        if let expectedActivity,
           session.activity != expectedActivity || session.currentCommand != expectedCommand ||
            persistence?.capturedCompletions != expectedCompletions { throw CocoaError(.userCancelled) }
        isReplacing = true; savingTransition = true; completingBeforeQuit = true
        onReplacementState?(true)
        try await completeSwitch(to: target, expectedIdentity: expectedIdentity, requiresIdle: requiresIdle)
    }

    private func completeSwitch(to target: (SavedSession, RenderedSnapshot)?,
                                expectedIdentity: UUID, requiresIdle: Bool) async throws {
        var target = target
        var protectedID: UUID?
        do {
            if let selected = target, let persistence {
                let metadata = try await persistence.protectArchive(selected.0.id)
                protectedID = metadata.id
                target = (metadata, selected.1)
            }
            try await session.synchronizeCompletedOutput()
            completingBeforeQuit = false
            session.refreshActivity()
            guard session.identity == expectedIdentity,
                  !requiresIdle || (session.activity == .idle && session.promptInputEmpty != nil) else { throw CocoaError(.userCancelled) }
            // Resolve completion writes before marking their durable state archived.
            try await persistence?.flush()
            let draft: EditableDraft?
            if target != nil && session.pid > 0 && session.activity == .idle && session.promptInputEmpty == false {
                draft = try await session.captureDraft()
                session.drainAvailableOutput(); session.refreshActivity()
                guard session.activity == .idle, session.identity == expectedIdentity else { throw CocoaError(.userCancelled) }
            } else { draft = nil }
            if target != nil && session.pid > 0 && session.hasUncertainPromptInput {
                throw TranscriptStore.StoreError(message: "Draft capture is uncertain. The current shell was retained.")
            }
            if session.activity == .idle && (hasCompletedState || draft?.text.isEmpty == false) {
                saveCurrent(archived: true, draft: draft?.text.isEmpty == false ? draft : nil)
                try await persistence?.flush()
            } else if hasCompletedState { try await persistence?.archive(logicalIdentity) }
            else { try await persistence?.discardUnusedCheckpoint(logicalIdentity) }
        } catch {
            if let protectedID { await persistence?.releaseArchive(protectedID) }
            completingBeforeQuit = false; savingTransition = false; isReplacing = false
            onReplacementState?(false)
            throw error
        }
        cancelDraftDeadline()
        let previousID = logicalIdentity
        await withCheckedContinuation { continuation in session.stop { continuation.resume() } }
        await persistence?.releaseArchive(previousID)
        guard !stopped else {
            if let protectedID { await persistence?.releaseArchive(protectedID) }
            return
        }
        dismissalPhase = .ready
        let host = container
        detach(); makeTerminal()
        keepIdle = false; unreadResult = nil; failedDismissal = nil
        starred = target?.0.starred ?? false
        archiveIdentity = target?.0.id; reopened = target?.0; reopenedSnapshot = target?.1
        startupDirectory = target?.0.directory ?? NSHomeDirectory()
        draftToRestore = target?.0.draft
        lastNotice = nil
        if let target {
            try restoreSnapshot(target.1)
            var directory: ObjCBool = false
            if !FileManager.default.fileExists(atPath: startupDirectory, isDirectory: &directory) || !directory.boolValue ||
                !FileManager.default.isExecutableFile(atPath: startupDirectory) {
                startupDirectory = NSHomeDirectory()
                lastNotice = "The saved directory is unavailable. Opened in your home directory."
                onNotice?(lastNotice!)
            }
        }
        if let host { attach(to: host) }
        start()
        savingTransition = false; isReplacing = false
        onReplacementState?(false); onHistoryChanged?()
        if host != nil { focus() }
    }

    public func attach(to container: NSView) {
        self.container = container
        isAttached = true
        let insets = (container as? TerminalHostView).map { _ in TerminalHostView.terminalInsets } ?? NSEdgeInsetsZero
        terminalView.frame = NSRect(x: insets.left, y: insets.bottom,
                                    width: max(0, container.bounds.width - insets.left - insets.right),
                                    height: max(0, container.bounds.height - insets.top - insets.bottom))
        terminalView.autoresizingMask = [.width, .height]
        container.addSubview(terminalView)
        applyNativeColors()
        applyPendingSnapshot()
        terminalView.colorChanged(source: terminal, idx: nil)
        terminalView.mouseModeChanged(source: terminal)
        terminalView.feed(byteArray: [UInt8]()[...])
        session.resize(cols: terminal.cols, rows: terminal.rows)
    }

    public func detach() {
        isAttached = false
        container = nil
        terminalView.selectNone()
        terminalView.removeFromSuperview()
    }

    public func focus() { terminalView.window?.makeFirstResponder(terminalView) }
    public func stop(completion: (@MainActor () -> Void)? = nil) {
        cancelDraftDeadline()
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver); self.wakeObserver = nil }
        stopped = true; deadlineGeneration += 1; deadlineScheduler.cancel(); detach()
        session.stop { [weak self] in self?.savingTransition = false; completion?() }
    }
    public func captureExportSnapshot() -> RenderedSnapshot {
        session.drainAvailableOutput()
        return .capture(terminalView, atIdlePrompt: session.activity == .idle)
    }
    public func captureSnapshot() -> RenderedSnapshot { .capture(terminalView, atIdlePrompt: session.activity == .idle) }
    public var displayText: String { String(decoding: terminal.getBufferAsData(), as: UTF8.self) }
    public var dimensions: (cols: Int, rows: Int) { (terminal.cols, terminal.rows) }
    public func send(_ text: String) { if !savingTransition && !isReplacing { session.send(Array(text.utf8)) } }

    // Parser callbacks are delivered only while a renderer is attached. Responses
    // to terminal queries continue to reach the PTY while hidden.
    public func send(source: Terminal, data: ArraySlice<UInt8>) { session.send(Array(data), userInput: false) }
    public func selectionChanged(source: Terminal) { if isAttached { terminalView.selectionChanged(source: source) } }
    public func showCursor(source: Terminal) { if isAttached { terminalView.showCursor(source: source) } }
    public func hideCursor(source: Terminal) { if isAttached { terminalView.hideCursor(source: source) } }
    public func cursorStyleChanged(source: Terminal, newStyle: CursorStyle) {
        if isAttached { terminalView.cursorStyleChanged(source: source, newStyle: newStyle) }
    }
    public func scrolled(source: Terminal, yDisp: Int) { if isAttached { terminalView.scrolled(source: source, yDisp: yDisp) } }
    public func linefeed(source: Terminal) { if isAttached { terminalView.linefeed(source: source) } }
    public func bufferActivated(source: Terminal) { if isAttached { terminalView.bufferActivated(source: source) } }
    public func synchronizedOutputChanged(source: Terminal, active: Bool) {
        if isAttached { terminalView.synchronizedOutputChanged(source: source, active: active) }
    }
    public func mouseModeChanged(source: Terminal) { if isAttached { terminalView.mouseModeChanged(source: source) } }
    public func colorChanged(source: Terminal, idx: Int?) { if isAttached { terminalView.colorChanged(source: source, idx: idx) } }
    public func setForegroundColor(source: Terminal, color: Color) {
        if isAttached { terminalView.setForegroundColor(source: source, color: color) }
    }
    public func setBackgroundColor(source: Terminal, color: Color) {
        if isAttached { terminalView.setBackgroundColor(source: source, color: color) }
    }
    public func setCursorColor(source: Terminal, color: Color?) {
        if isAttached { terminalView.setCursorColor(source: source, color: color, textColor: nil) }
    }
    public func sizeChanged(source: Terminal) { session.resize(cols: source.cols, rows: source.rows) }
    public func send(source: TerminalView, data: ArraySlice<UInt8>) {
        if !savingTransition && !isReplacing { session.send(Array(data)) }
    }
    public func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) { session.resize(cols: newCols, rows: newRows) }
    public func setTerminalTitle(source: TerminalView, title: String) {}
    public func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    public func scrolled(source: TerminalView, position: Double) {}
    public func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
}
