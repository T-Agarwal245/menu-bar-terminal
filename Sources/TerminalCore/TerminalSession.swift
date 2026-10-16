import Foundation
import Darwin
import PTYSupport

/// Owns the PTY independently of any window. All state and callbacks use the main queue.
@MainActor public final class TerminalSession {
    public private(set) var identity = UUID()
    public private(set) var pid: pid_t = 0
    public var onOutput: (([UInt8]) -> Void)?
    public var onExit: ((Int32) -> Void)?
    private var master: Int32 = -1
    private var reader: DispatchSourceRead?
    private var writer: DispatchSourceWrite?
    private var child: DispatchSourceProcess?
    private var pendingInput = Data()
    private var shim: URL?
    private var stopping = false

    public init() {}

    public func start(environment: [String: String] = ProcessInfo.processInfo.environment,
                      directory: String = NSHomeDirectory(), cols: Int = 80, rows: Int = 24) throws {
        guard pid == 0 else { return }
        stopping = false
        identity = UUID()
        let shim = FileManager.default.temporaryDirectory.appendingPathComponent("menu-bar-zsh-\(identity.uuidString)")
        try FileManager.default.createDirectory(at: shim, withIntermediateDirectories: false,
                                               attributes: [.posixPermissions: 0o700])
        self.shim = shim
        // zsh reads /etc/zshenv first. Restore the inherited ZDOTDIR before sourcing
        // the user's .zshenv, then let zsh itself load .zshrc using the resulting value.
        let startup = """
        if [[ ${MBT_ZDOTDIR_SET-} == 1 ]]; then
          export ZDOTDIR=$MBT_ZDOTDIR
        else
          unset ZDOTDIR
        fi
        unset MBT_ZDOTDIR MBT_ZDOTDIR_SET
        if [[ -r ${ZDOTDIR-$HOME}/.zshenv ]]; then
          source "${ZDOTDIR-$HOME}/.zshenv"
        fi
        """
        do {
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
            removeShim()
            throw error
        }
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

    public func send(_ bytes: [UInt8]) {
        guard master >= 0, !stopping else { return }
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
            if count > 0 { drained += count; onOutput?(Array(buffer.prefix(count))); continue }
            if count < 0 && errno == EINTR { continue }
            if count == 0 || (count < 0 && errno != EAGAIN && errno != EWOULDBLOCK) {
                reader?.cancel()
            }
            break
        }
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

    public func stop() {
        stopping = true // Set before signaling: termination must never create a replacement.
        guard pid > 0 else { closeDescriptors(); removeShim(); return }
        let foreground = master >= 0 ? tcgetpgrp(master) : -1
        if foreground > 0 && foreground != getpgrp() { kill(-foreground, SIGHUP) }
        kill(-pid, SIGHUP)
        kill(pid, SIGHUP)
        // Bound shutdown even if a shell/job traps HUP. Only directly known groups are owned here.
        if foreground > 0 && foreground != getpgrp() { kill(-foreground, SIGKILL) }
        kill(-pid, SIGKILL)
        kill(pid, SIGKILL)
        var status: Int32 = 0
        while waitpid(pid, &status, 0) < 0 && errno == EINTR {}
        pid = 0
        closeDescriptors()
        removeShim()
    }

    private func closeDescriptors() {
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
