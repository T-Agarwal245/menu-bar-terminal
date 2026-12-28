import Foundation
import Darwin
import PTYSupport

/// Owns the PTY independently of any window. All state and callbacks use the main queue.
@MainActor public final class TerminalSession {
    public private(set) var identity = UUID()
    public private(set) var pid: pid_t = 0
    public var onOutput: (([UInt8]) -> Void)?
    public var onExit: ((Int32) -> Void)?
    public private(set) var activity: ShellActivity = .starting
    public private(set) var activityExplanation = "Starting shell integration."
    public private(set) var currentDirectory = ""
    public private(set) var currentCommand: String?
    public private(set) var lastCommand: CommandRecord?
    public var onActivity: (() -> Void)?
    public var onCommandCompleted: ((CommandRecord) -> Void)?
    public var onBackgroundWorkCompleted: (() -> Void)?
    private var completions: [Int: CommandRecord] = [:]
    private var outputPending = Data()
    private var completionWaiters: [CheckedContinuation<Void, Error>] = []
    private var completionDeadline: DispatchWorkItem?
    private var control: Int32 = -1
    private var controlReader: DispatchSourceRead?
    private var controlBuffer = Data()
    private var startupDeadline: DispatchWorkItem?
    private var shellIdentity: UInt64 = 0
    private var promptReliable = false
    private var awaitingInputEvidence = false
    public private(set) var promptInputEmpty: Bool?
    private var draftWaiter: CheckedContinuation<EditableDraft, Error>?
    private var draftNonce: String?
    private var draftDeadline: DispatchWorkItem?
    private var requests: Int32 = -1
    public var hasUncertainPromptInput: Bool { atPrompt && promptInputEmpty == nil && jobs.isEmpty }
    private var atPrompt = false
    private var jobs: [pid_t: UInt64] = [:]
    private var jobMonitors: [pid_t: DispatchSourceProcess] = [:]
    private var master: Int32 = -1
    private var reader: DispatchSourceRead?
    private var writer: DispatchSourceWrite?
    private var child: DispatchSourceProcess?
    private var pendingInput = Data()
    private var shim: URL?
    private var stopping = false
    public private(set) var isShutdownComplete = true
    private var stopCallbacks: [@MainActor () -> Void] = []

    /// Rendered text around the cursor, or nil while a full-screen program owns the display.
    public var promptContext: (() -> PromptContext?)?
    /// The running command appears to be stopped at a question or password prompt.
    public private(set) var isAwaitingInput = false
    private var shownPrompt = ""
    private var promptCheck: DispatchWorkItem?
    private var lastOutput = DispatchTime.now()
    private var printedSinceSubmit = false
    private static let promptQuiet = 1.0

    public init() {}

    public func start(environment: [String: String] = ProcessInfo.processInfo.environment,
                      directory: String = NSHomeDirectory(), cols: Int = 80, rows: Int = 24, draft: EditableDraft? = nil) throws {
        guard pid == 0, isShutdownComplete else { return }
        stopping = false
        identity = UUID()
        atPrompt = false; promptInputEmpty = nil
        completions.removeAll(); outputPending.removeAll()
        currentCommand = nil
        lastCommand = nil
        currentDirectory = directory
        setActivity(.starting, "Starting shell integration.")
        let shim = FileManager.default.temporaryDirectory.appendingPathComponent("menu-bar-zsh-\(identity.uuidString)")
        try FileManager.default.createDirectory(at: shim, withIntermediateDirectories: false,
                                               attributes: [.posixPermissions: 0o700])
        self.shim = shim
        // zsh reads /etc/zshenv first. Restore the inherited ZDOTDIR before sourcing
        // the user's .zshenv, then let zsh itself load .zshrc using the resulting value.
        let startup = """
        exec {__mbt_display_fd}>&1
        if [[ ${MBT_ZDOTDIR_SET-} == 1 ]]; then
          export ZDOTDIR=$MBT_ZDOTDIR
        else
          unset ZDOTDIR
        fi
        unset MBT_ZDOTDIR MBT_ZDOTDIR_SET
        if [[ -r ${ZDOTDIR-$HOME}/.zshenv ]]; then
          source "${ZDOTDIR-$HOME}/.zshenv"
        fi
        typeset -g __mbt_root='\(shim.path)'
        typeset -g __mbt_zdotdir_set=${+ZDOTDIR}
        typeset -g __mbt_zdotdir=${ZDOTDIR-}
        if [[ -o rcs ]]; then export ZDOTDIR=$__mbt_root; fi
        """
        let rc = """
        if [[ $__mbt_zdotdir_set == 1 ]]; then
          export ZDOTDIR=$__mbt_zdotdir
        else
          unset ZDOTDIR
        fi
        unset __mbt_zdotdir_set __mbt_zdotdir
        if [[ -r ${ZDOTDIR-$HOME}/.zshrc ]]; then
          source "${ZDOTDIR-$HOME}/.zshrc"
        fi
        source "$__mbt_root/integration.zsh"
        """
        do {
            try rc.write(to: shim.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
            try ShellIntegration.script.write(to: shim.appendingPathComponent("integration.zsh"), atomically: true, encoding: .utf8)
            let fifo = shim.appendingPathComponent("activity").path
            guard mkfifo(fifo, 0o600) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            control = Darwin.open(fifo, O_RDWR | O_NONBLOCK | O_CLOEXEC)
            guard control >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            let requestPath = shim.appendingPathComponent("requests").path
            guard mkfifo(requestPath, 0o600) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            requests = Darwin.open(requestPath, O_RDWR | O_NONBLOCK | O_CLOEXEC)
            guard requests >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            if let draft {
                guard draft.isValid else { throw CocoaError(.fileReadCorruptFile) }
                let data = Data("\(draft.cursor)\0\(draft.text)\0".utf8)
                try data.write(to: shim.appendingPathComponent("restore"), options: .atomic)
            }
            try startup.write(to: shim.appendingPathComponent(".zshenv"), atomically: true, encoding: .utf8)
            var env = environment
            env["HOME"] = env["HOME"] ?? NSHomeDirectory()
            env["TERM"] = "xterm-256color"
            env["COLORTERM"] = "truecolor"
            env["MBT_ZDOTDIR_SET"] = environment["ZDOTDIR"] == nil ? "0" : "1"
            env["MBT_ZDOTDIR"] = environment["ZDOTDIR"] ?? ""
            env["ZDOTDIR"] = shim.path
            let args: [UnsafeMutablePointer<CChar>?] = ["zsh", "-i"].map { $0.withCString { strdup($0) } } + [nil]
            let vars = env.sorted { $0.key < $1.key }.map { strdup("\($0.key)=\($0.value)") } + [nil]
            defer { args.forEach { free($0) }; vars.forEach { free($0) } }
            pid = args.withUnsafeBufferPointer { argv in
                vars.withUnsafeBufferPointer { envp in
                    terminal_spawn(&master, "/bin/zsh", argv.baseAddress!, envp.baseAddress!, directory,
                                   UInt16(clamping: cols), UInt16(clamping: rows))
                }
            }
            guard pid > 0 else { pid = 0; throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        } catch {
            closeDescriptors()
            removeShim()
            throw error
        }
        shellIdentity = terminal_process_identity(pid)
        let activitySource = DispatchSource.makeReadSource(fileDescriptor: control, queue: .main)
        controlReader = activitySource
        let controlFD = control
        activitySource.setCancelHandler { Darwin.close(controlFD) }
        activitySource.setEventHandler { [weak self] in self?.drainActivity() }
        activitySource.activate()
        let deadline = DispatchWorkItem { [weak self] in
            guard let self, activity == .starting else { return }
            setActivity(.uncertain, "Shell integration is unavailable; this session will be kept alive.")
        }
        startupDeadline = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: deadline)
        let descriptor = dup(master)
        guard descriptor >= 0 else { stop(); throw POSIXError(.EMFILE) }
        _ = fcntl(descriptor, F_SETFD, FD_CLOEXEC)
        let readSource = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: .main)
        reader = readSource
        readSource.setCancelHandler { Darwin.close(descriptor) }
        readSource.setEventHandler { [weak self] in self?.drain() }
        readSource.activate()
        let monitor = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        child = monitor
        monitor.setEventHandler { [weak self] in self?.childExited() }
        monitor.activate()
    }

    public func send(_ bytes: [UInt8], userInput: Bool = true) {
        guard master >= 0, !stopping else { return }
        if userInput, !bytes.isEmpty { noteSubmission(bytes) }
        // Input can launch work before its structured start event reaches us.
        if userInput, !bytes.isEmpty {
            drainActivity()
            // A draft typed while background work runs must remain protected
            // when the final job exits; that exit does not prove an empty prompt.
            awaitingInputEvidence = bytes.contains { $0 >= 32 || $0 == 10 || $0 == 13 }
            atPrompt = false; promptInputEmpty = nil
            if activity == .idle {
                setActivity(.uncertain, "Input pending; waiting for shell activity.")
            }
        }
        pendingInput.append(contentsOf: bytes)
        flushInput()
    }

    private func flushInput() {
        while !pendingInput.isEmpty {
            let count = pendingInput.withUnsafeBytes { Darwin.write(master, $0.baseAddress, $0.count) }
            if count > 0 { pendingInput.removeFirst(count); continue }
            if count < 0 && errno == EINTR { continue }
            if count < 0 && (errno == EAGAIN || errno == EWOULDBLOCK) {
                if writer == nil {
                    let descriptor = dup(master)
                    guard descriptor >= 0 else { pendingInput.removeAll(); return }
                    _ = fcntl(descriptor, F_SETFD, FD_CLOEXEC)
                    let source = DispatchSource.makeWriteSource(fileDescriptor: descriptor, queue: .main)
                    source.setCancelHandler { Darwin.close(descriptor) }
                    writer = source
                    source.setEventHandler { [weak self] in self?.flushInput() }
                    source.activate()
                }
                return
            }
            pendingInput.removeAll()
        }
        writer?.cancel()
        writer = nil
    }

    /// Limit each delivery so a noisy command cannot monopolize the app's event loop.
    private func drain(limit: Int = 262_144) {
        guard master >= 0 else { return }
        var buffer = [UInt8](repeating: 0, count: 16_384)
        var drained = 0
        while drained < limit {
            let count = Darwin.read(master, &buffer, buffer.count)
            if count > 0 {
                drained += count
                if !printedSinceSubmit { printedSinceSubmit = buffer.prefix(count).contains { $0 > 32 } }
                deliverOutput(Data(buffer.prefix(count)))
                continue
            }
            if count < 0 && errno == EINTR { continue }
            if count == 0 || (count < 0 && errno != EAGAIN && errno != EWOULDBLOCK) {
                reader?.cancel()
            }
            break
        }
        if drained > 0 { noteOutput() }
    }

    // Waiting for input has no kernel notification. Output that ends in prompt-like
    // text arms one deadline; ordinary output, silent commands and idle shells never
    // schedule a wakeup.
    private func noteOutput() {
        guard printedSinceSubmit, !stopping else { return }
        lastOutput = .now()
        if isAwaitingInput && !promptStillShown() { setAwaitingInput(false) }
        if !isAwaitingInput && promptCheck == nil && mayShowPrompt() { schedulePromptCheck(at: lastOutput + Self.promptQuiet) }
    }

    private func schedulePromptCheck(at time: DispatchTime) {
        let check = DispatchWorkItem { [weak self] in
            guard let self else { return }
            promptCheck = nil
            // Metadata for the command may still be queued behind its first output.
            drainActivity()
            guard activity == .running, currentCommand != nil, !isAwaitingInput else { return }
            let due = lastOutput + Self.promptQuiet
            if due > .now() {
                if mayShowPrompt() { schedulePromptCheck(at: due) }
                return
            }
            guard let context = promptContext?(), let mode = inputMode(),
                  let prompt = PromptDetector.prompt(in: context, mode: mode) else { return }
            shownPrompt = prompt
            setAwaitingInput(true)
        }
        promptCheck = check
        DispatchQueue.main.asyncAfter(deadline: time, execute: check)
    }

    private func mayShowPrompt() -> Bool { promptContext?().map(PromptDetector.mayBePrompt) ?? false }

    /// Typing part of an answer keeps the prompt; anything else printed ends it.
    private func promptStillShown() -> Bool {
        guard let context = promptContext?() else { return false }
        return context.cursorLine.trimmingCharacters(in: .whitespaces).hasPrefix(shownPrompt) || context.previousLine == shownPrompt
    }

    /// A line-mode program resumes on Return; a single-key prompt resumes on any key.
    private func noteSubmission(_ bytes: [UInt8]) {
        guard inputMode() == .keys || bytes.contains(where: { $0 == 10 || $0 == 13 || $0 == 3 || $0 == 4 }) else { return }
        printedSinceSubmit = false
        promptCheck?.cancel(); promptCheck = nil
        setAwaitingInput(false)
    }

    private func setAwaitingInput(_ value: Bool) {
        guard isAwaitingInput != value else { return }
        isAwaitingInput = value
        onActivity?()
    }

    private func inputMode() -> PromptInputMode? {
        var settings = termios()
        guard master >= 0, tcgetattr(master, &settings) == 0 else { return nil }
        if settings.c_lflag & tcflag_t(ICANON) == 0 { return .keys }
        return settings.c_lflag & tcflag_t(ECHO) == 0 ? .hiddenLine : .line
    }

    // The private FIFO carries metadata; a matching in-stream marker orders
    // capture before the next command's echo/output, even with pasted commands.
    private func deliverOutput(_ bytes: Data) {
        guard let shim else { onOutput?(Array(bytes)); return }
        let prefix = Data("\u{1b}]777;mbt;\(shim.lastPathComponent);".utf8)
        outputPending.append(bytes)
        while !outputPending.isEmpty {
            if let range = outputPending.range(of: prefix) {
                if range.lowerBound > outputPending.startIndex {
                    onOutput?(Array(outputPending[..<range.lowerBound]))
                    outputPending.removeSubrange(..<range.lowerBound)
                }
                guard let end = outputPending.firstIndex(of: 7) else {
                    if outputPending.count > prefix.count + 24 {
                        onOutput?(Array(outputPending.prefix(1))); outputPending.removeFirst(); continue
                    }
                    return
                }
                let number = Int(String(decoding: outputPending.dropFirst(prefix.count).prefix(end - outputPending.startIndex - prefix.count), as: UTF8.self))
                outputPending.removeSubrange(...end)
                drainActivity()
                if let number, let record = completions.removeValue(forKey: number), !stopping {
                    onCommandCompleted?(record)
                }
                if completions.isEmpty {
                    finishCompletionWaiters()
                }
            } else {
                var retained = min(prefix.count - 1, outputPending.count)
                while retained > 0 && outputPending.suffix(retained) != prefix.prefix(retained) { retained -= 1 }
                let count = outputPending.count - retained
                if count > 0 { onOutput?(Array(outputPending.prefix(count))); outputPending.removeFirst(count) }
                return
            }
        }
    }

    /// An event-driven barrier for metadata already received ahead of PTY bytes.
    public func synchronizeCompletedOutput() async throws {
        drainActivity()
        drainAvailableOutput()
        if !completions.isEmpty {
            try await withCheckedThrowingContinuation { completionWaiters.append($0)
                if completionDeadline == nil {
                    let deadline = DispatchWorkItem { [weak self] in
                        self?.finishCompletionWaiters(error: TranscriptStore.StoreError(message:
                            "Completed-command output could not be synchronized. The previous save is intact."))
                    }
                    completionDeadline = deadline
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: deadline)
                }
            }
        }
    }
    private func finishCompletionWaiters(error: Error? = nil) {
        completionDeadline?.cancel(); completionDeadline = nil
        let waiting = completionWaiters; completionWaiters.removeAll()
        for waiter in waiting {
            if let error { waiter.resume(throwing: error) } else { waiter.resume() }
        }
    }

    public func drainAvailableOutput() {
        let available = master >= 0 ? terminal_available(master) : 0
        drain(limit: max(16_384, Int(available)))
    }

    private func childExited() {
        guard pid > 0, !stopping else { return }
        // The child has exited: drain the remaining kernel PTY buffer before closing.
        let available = terminal_available(master)
        drain(limit: max(16_384, Int(available)))
        var status: Int32 = 0
        while waitpid(pid, &status, 0) < 0 && errno == EINTR {}
        pid = 0
        closeDescriptors()
        removeShim()
        onExit?(status)
    }

    public func resize(cols: Int, rows: Int) {
        guard master >= 0 else { return }
        var size = winsize(ws_row: UInt16(clamping: max(1, rows)), ws_col: UInt16(clamping: max(1, cols)),
                           ws_xpixel: 0, ws_ypixel: 0)
        _ = ioctl(master, TIOCSWINSZ, &size)
    }

    public func stop(completion: (@MainActor () -> Void)? = nil) {
        if let completion { stopCallbacks.append(completion) }
        if stopping && !isShutdownComplete { return }
        stopping = true // Set before signaling: termination must never create a replacement.
        guard pid > 0 else {
            closeDescriptors(); removeShim(); finishStop(); return
        }
        drainAvailableOutput()
        drainActivity()
        let shell = pid
        let paused = jobs.filter { terminal_process_stopped($0.key) != 0 }
        let stamp = shellIdentity
        let foreground = master >= 0 ? tcgetpgrp(master) : -1
        isShutdownComplete = false
        pid = 0
        // Cancellation releases all duplicated PTY descriptors on the main queue.
        // Never wait on that queue for a child that is exiting through tty teardown.
        closeDescriptors()
        removeShim()
        Task.detached { [weak self] in
            for (job, jobStamp) in paused {
                terminal_hangup_paused_job(job, jobStamp, shell)
            }
            terminal_shutdown(shell, foreground, stamp)
            await self?.finishStop()
        }
    }

    private func finishStop() {
        isShutdownComplete = true
        let callbacks = stopCallbacks
        stopCallbacks.removeAll()
        callbacks.forEach { $0() }
    }

    /// Synchronously consume pending events before a destructive decision.
    public func refreshActivity() {
        drainActivity()
        guard pid > 0 else { return }
        let foreground = master >= 0 ? tcgetpgrp(master) : -1
        if foreground > 0 && foreground != pid {
            setActivity(.running, "A foreground program is running or waiting for input.")
        }
    }

    public var needsQuitConfirmation: Bool {
        refreshActivity()
        return pid > 0 && (activity != .idle || promptInputEmpty != true)
    }

    private func setActivity(_ value: ShellActivity, _ explanation: String) {
        if value != .running || currentCommand == nil { isAwaitingInput = false }
        activity = value
        activityExplanation = explanation
        onActivity?()
    }

    private func drainActivity() {
        guard control >= 0 else { return }
        var bytes = [UInt8](repeating: 0, count: 8192)
        while true {
            let count = Darwin.read(control, &bytes, bytes.count)
            if count > 0 { controlBuffer.append(contentsOf: bytes.prefix(count)) }
            else if count < 0 && errno == EINTR { continue }
            else { break }
            if controlBuffer.count > 1_048_576 {
                controlBuffer.removeAll()
                atPrompt = false
                setActivity(.uncertain, "Shell activity exceeded the channel limit; this session will be kept alive.")
                return
            }
        }
        // Seven NUL-terminated fields per event; arbitrary Unicode/newlines are data.
        while true {
            var ends: [Data.Index] = []
            for index in controlBuffer.indices where controlBuffer[index] == 0 {
                ends.append(index)
                if ends.count == 7 { break }
            }
            guard ends.count == 7 else { break }
            var start = controlBuffer.startIndex
            let fields = ends.map { end -> String in
                defer { start = end + 1 }
                return String(decoding: controlBuffer[start..<end], as: UTF8.self)
            }
            controlBuffer.removeSubrange(..<(ends[6] + 1))
            acceptActivity(fields)
        }
    }

    private func acceptActivity(_ fields: [String]) {
        guard let shim, fields[0] == shim.lastPathComponent, Int32(fields[2]) == pid else {
            atPrompt = false
            setActivity(.uncertain, "Unrecognized shell activity; this session will be kept alive.")
            return
        }
        if fields[1] != "ready" { startupDeadline?.cancel(); startupDeadline = nil }
        currentDirectory = fields[4]
        switch fields[1] {
        case "ready":
            setActivity(.starting, "Waiting for the first shell prompt.")
        case "input:empty", "input:nonempty":
            guard currentCommand == nil else { return }
            if fields[1] == "input:empty" && awaitingInputEvidence { return }
            awaitingInputEvidence = false
            promptInputEmpty = fields[1] == "input:empty"
            atPrompt = true
            updateJobs(fields[6])
        case let kind where kind.hasPrefix("capture:"):
            guard let nonce = draftNonce, kind == "capture:" + nonce else { return }
            let url = shim.appendingPathComponent("capture-" + nonce)
            defer { try? FileManager.default.removeItem(at: url) }
            guard let data = try? Data(contentsOf: url),
                  let first = data.firstIndex(of: 0), data.last == 0,
                  let cursor = Int(String(decoding: data[..<first], as: UTF8.self)),
                  let text = String(data: data[(first + 1)..<(data.count - 1)], encoding: .utf8) else {
                finishDraft(error: CocoaError(.fileReadCorruptFile)); return
            }
            let value = EditableDraft(text: text, cursor: cursor)
            guard value.isValid, activity == .idle else { finishDraft(); return }
            finishDraft(value)
        case "start":
            awaitingInputEvidence = false
            promptInputEmpty = nil
            atPrompt = false
            currentCommand = fields[5]
            updateJobs(fields[6])
            setActivity(.running, "A command is running or waiting for input.")
        case let kind where kind.hasPrefix("prompt:"):
            if !fields[5].isEmpty, let result = Int32(fields[3]) {
                lastCommand = CommandRecord(text: fields[5], directory: currentDirectory, exitStatus: result)
                if let sequence = Int(fields[1].dropFirst(7)) {
                    completions[sequence] = lastCommand
                    if completions.count > 4096 { completions.removeAll() }
                }
            }
            currentCommand = nil
            awaitingInputEvidence = false
            atPrompt = true; promptInputEmpty = nil
            updateJobs(fields[6])
        default:
            atPrompt = false
            setActivity(.uncertain, "Unknown shell activity; this session will be kept alive.")
        }
    }

    private func updateJobs(_ description: String) {
        jobMonitors.values.forEach { $0.cancel() }; jobMonitors.removeAll(); jobs.removeAll()
        promptReliable = true
        // zsh jobstates values: running:+:123=running:124=suspended
        for job in description.split(separator: ";") {
            for process in job.split(separator: ":", omittingEmptySubsequences: false).dropFirst(2) {
                let parts = process.split(separator: "=", maxSplits: 1)
                guard parts.count == 2, let jobPID = Int32(parts[0]) else { promptReliable = false; continue }
                let stamp = terminal_process_identity(jobPID)
                let alive = terminal_process_alive(jobPID, stamp)
                if alive < 0 {
                    if kill(jobPID, 0) == 0 || errno != ESRCH { promptReliable = false }
                    continue
                }
                if alive == 0 { continue }
                guard parts[1].hasPrefix("running") || parts[1].hasPrefix("suspended") else {
                    promptReliable = false
                    continue
                }
                guard terminal_same_session(jobPID, pid) != 0 else { promptReliable = false; continue }
                jobs[jobPID] = stamp
                let source = DispatchSource.makeProcessSource(identifier: jobPID, eventMask: .exit, queue: .main)
                source.setEventHandler { [weak self] in
                    guard let self, jobs[jobPID] == stamp else { return }
                    jobs.removeValue(forKey: jobPID)
                    jobMonitors.removeValue(forKey: jobPID)?.cancel()
                    if atPrompt { classifyPrompt() }
                    if jobs.isEmpty && atPrompt && !stopping {
                        drainAvailableOutput()
                        onBackgroundWorkCompleted?()
                    }
                }
                jobMonitors[jobPID] = source
                source.activate()
            }
        }
        if promptReliable {
            if atPrompt { classifyPrompt() }
        } else { setActivity(.uncertain, "Job ownership is uncertain; this session will be kept alive.") }
    }

    private func classifyPrompt() {
        guard promptReliable else {
            setActivity(.uncertain, "Job ownership is uncertain; this session will be kept alive.")
            return
        }
        if jobs.isEmpty && promptInputEmpty == nil {
            setActivity(.uncertain, "Waiting for reliable prompt input state.")
            return
        }
        setActivity(jobs.isEmpty ? .idle : .running, jobs.isEmpty
            ? "Ready for a command."
            : "Background or paused work is attached to this session.")
    }

    /// Fresh ZLE capture, delivered out-of-band; never types a command or Enter.
    public func captureDraft() async throws -> EditableDraft {
        refreshActivity()
        guard activity == .idle, promptInputEmpty != nil, requests >= 0, draftWaiter == nil else {
            throw TranscriptStore.StoreError(message: "Editable input could not be captured safely. The shell was retained.")
        }
        let nonce = UUID().uuidString
        draftNonce = nonce
        return try await withCheckedThrowingContinuation { continuation in
            draftWaiter = continuation
            let deadline = DispatchWorkItem { [weak self] in
                self?.finishDraft(error: TranscriptStore.StoreError(message: "Shell draft capture did not respond. The shell was retained."))
            }
            draftDeadline = deadline
            DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: deadline)
            let bytes = Array((nonce + "\n").utf8)
            let count = bytes.withUnsafeBytes { Darwin.write(requests, $0.baseAddress, $0.count) }
            if count != bytes.count { finishDraft(error: POSIXError(.EIO)) }
        }
    }
    private func finishDraft(_ value: EditableDraft? = nil, error: Error? = nil) {
        draftDeadline?.cancel(); draftDeadline = nil; draftNonce = nil
        let waiter = draftWaiter; draftWaiter = nil
        if let value { waiter?.resume(returning: value) }
        else { waiter?.resume(throwing: error ?? CocoaError(.userCancelled)) }
    }

    private func closeDescriptors() {
        finishDraft()
        promptCheck?.cancel(); promptCheck = nil
        isAwaitingInput = false; printedSinceSubmit = false
        if requests >= 0 { Darwin.close(requests); requests = -1 }
        startupDeadline?.cancel(); startupDeadline = nil
        jobMonitors.values.forEach { $0.cancel() }; jobMonitors.removeAll(); jobs.removeAll()
        if let controlReader {
            controlReader.cancel()
            self.controlReader = nil
        } else if control >= 0 { Darwin.close(control) }
        control = -1
        controlBuffer.removeAll()
        completions.removeAll()
        finishCompletionWaiters()
        reader?.cancel(); reader = nil
        writer?.cancel(); writer = nil
        child?.cancel(); child = nil
        if master >= 0 {
            Darwin.close(master)
            master = -1
        }
        pendingInput.removeAll()
    }

    private func removeShim() {
        if let shim { try? FileManager.default.removeItem(at: shim) }
        shim = nil
    }
}
