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

    public override init() {
        super.init()
        makeTerminal()
        session.onOutput = { [weak self] bytes in
            guard let self else { return }
            if isAttached {
                terminalView.feed(byteArray: bytes[...])
                renderedBatches += 1
            } else {
                terminal.feed(buffer: bytes[...])
            }
        }
        session.onExit = { [weak self] _ in
            guard let self, !stopped else { return }
            guard !isReplacing else { return }
            rebuildAndStart()
        }
    }

    private func makeTerminal() {
        restoreIdentity = session.identity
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
    }

    public func start() {
        guard !stopped, session.pid == 0 else { return }
        applyPendingSnapshot()
        do {
            if let launchSession { try launchSession() }
            else { try session.start(cols: terminal.cols, rows: terminal.rows) }
            lastError = nil
        } catch {
            let message = "Could not start zsh: \(error.localizedDescription)"
            lastError = message
            onError?(message)
            terminal.feed(text: message + "\r\n")
        }
    }

    /// Both explicit replacement and shell exit rebuild through this owner.
    private func rebuildAndStart() {
        let host = container
        detach()
        makeTerminal()
        if let host { attach(to: host) }
        start()
        if host != nil { focus() }
    }

    public func replaceSession() {
        guard !stopped, !isReplacing else { return }
        isReplacing = true
        onReplacementState?(true)
        session.stop { [weak self] in
            guard let self else { return }
            if !stopped { rebuildAndStart() }
            isReplacing = false
            onReplacementState?(false)
        }
    }

    public func attach(to container: NSView) {
        self.container = container
        isAttached = true
        terminalView.frame = container.bounds
        terminalView.autoresizingMask = [.width, .height]
        container.addSubview(terminalView)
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
    public func stop(completion: (@MainActor () -> Void)? = nil) { stopped = true; detach(); session.stop(completion: completion) }
    public func captureSnapshot() -> RenderedSnapshot { .capture(terminalView, atIdlePrompt: session.activity == .idle) }
    public var displayText: String { String(decoding: terminal.getBufferAsData(), as: UTF8.self) }
    public var dimensions: (cols: Int, rows: Int) { (terminal.cols, terminal.rows) }
    public func send(_ text: String) { session.send(Array(text.utf8)) }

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
    public func send(source: TerminalView, data: ArraySlice<UInt8>) { session.send(Array(data)) }
    public func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) { session.resize(cols: newCols, rows: newRows) }
    public func setTerminalTitle(source: TerminalView, title: String) {}
    public func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    public func scrolled(source: TerminalView, position: Double) {}
    public func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
}
