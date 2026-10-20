import XCTest
import Darwin
import PTYSupport
@testable import TerminalCore

@MainActor final class ShellActivityTests: XCTestCase {
    private func until(_ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(8)
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), "Shell condition timed out", file: file, line: line)
    }

    private func fixture(rc: String = "", integration: Bool = true) throws -> (TerminalSession, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("shell-check-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try ("PROMPT='TEST> '\n" + rc).write(to: root.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        if !integration {
            try "unsetopt RCS\n".write(to: root.appendingPathComponent(".zshenv"), atomically: true, encoding: .utf8)
        }
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = root.path
        env.removeValue(forKey: "ZDOTDIR")
        let session = TerminalSession()
        try session.start(environment: env, directory: root.path)
        return (session, root)
    }

    func testFreshDraftCaptureAndRestoreWithoutExecution() async throws {
        let (session, root) = try fixture(rc: "bindkey -e")
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.promptInputEmpty == true }
        let text = "print 'héllo\n世界'"
        session.send(Array(("\u{1b}[200~" + text + "\u{1b}[201~").utf8))
        try await until { session.promptInputEmpty == false && session.activity == .idle }
        session.send([2, 2])
        try await Task.sleep(for: .milliseconds(100))
        let draft = try await session.captureDraft()
        XCTAssertEqual(draft.text, text)
        XCTAssertEqual(draft.cursor, text.unicodeScalars.count - 2)
        session.stop()
        try await until { session.isShutdownComplete }
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = root.path; env.removeValue(forKey: "ZDOTDIR")
        try session.start(environment: env, directory: root.path, draft: draft)
        try await until { session.promptInputEmpty == false && session.activity == .idle }
        let restored = try await session.captureDraft()
        XCTAssertEqual(restored, draft)
        XCTAssertNil(session.lastCommand)
    }

    func testDraftCapturePreservesCustomWidgetsAndFailsClosedWhenHandlerRemoved() async throws {
        let (session, root) = try fixture(rc: """
        bindkey -e
        custom_input() { BUFFER="custom 世界"; CURSOR=7; }
        zle -N custom_input
        bindkey '^X' custom_input
        """)
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.promptInputEmpty == true }
        session.send([24])
        try await until { session.promptInputEmpty == false && session.activity == .idle }
        let draft = try await session.captureDraft()
        XCTAssertEqual(draft, EditableDraft(text: "custom 世界", cursor: 7))
        session.send([21])
        try await until { session.promptInputEmpty == true }
        session.send(Array("zle -F $__mbt_request_fd\n".utf8))
        try await until { session.lastCommand != nil && session.promptInputEmpty == true }
        session.send(Array("unreliable".utf8))
        try await until { session.promptInputEmpty == false }
        do { _ = try await session.captureDraft(); XCTFail("Removed integration must not return stale draft") }
        catch { XCTAssertGreaterThan(session.pid, 0) }
    }

    func testContinuationPromptCapturesWholeUnsubmittedCommand() async throws {
        let (session, root) = try fixture(rc: "bindkey -e")
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.promptInputEmpty == true }
        session.send(Array("print 'first line\n".utf8))
        try await until { session.promptInputEmpty == false && session.activity == .idle }
        session.send(Array("second line".utf8))
        try await Task.sleep(for: .milliseconds(100))
        let draft = try await session.captureDraft()
        XCTAssertEqual(draft.text, "print 'first line\nsecond line")
        XCTAssertEqual(draft.cursor, draft.text.unicodeScalars.count)
        XCTAssertNil(session.currentCommand)
        XCTAssertNil(session.lastCommand)
    }

    func testCompletionBoundariesExcludeNextPastedCommand() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        var output = ""
        var completions: [(String, String)] = []
        session.onOutput = { output += String(decoding: $0, as: UTF8.self) }
        session.onCommandCompleted = { completions.append(($0.text, output)) }
        try await until { session.activity == .idle }
        session.send(Array("print FIRST_RESULT\nprint SECOND_RESULT\nsleep 30\n".utf8))
        try await until { completions.count == 2 && session.currentCommand == "sleep 30" }
        guard completions.count == 2 else { XCTFail("Missing ordered completion events: \(output)"); return }
        XCTAssertTrue(completions[0].1.contains("FIRST_RESULT\r\n"))
        XCTAssertFalse(completions[0].1.contains("SECOND_RESULT\r\n"))
        XCTAssertTrue(completions[1].1.contains("SECOND_RESULT\r\n"))
        XCTAssertFalse(completions[1].1.contains("sleep 30\r\n"))
        XCTAssertFalse(output.contains("777;mbt;"), "Private boundary markers never appear as output")
    }

    func testCompletionBoundarySurvivesRedirectedShellOutput() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        var commands: [String] = []
        session.onCommandCompleted = { commands.append($0.text) }
        try await until { session.activity == .idle }
        session.send(Array("exec >/dev/null\n".utf8))
        try await until { commands.contains("exec >/dev/null") }
        session.send(Array("true\n".utf8))
        try await until { commands.contains("true") }
        try await session.synchronizeCompletedOutput()
    }

    func testDraftRemainsProtectedAfterBackgroundJobExit() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        session.send(Array("sleep 0.5 &\n".utf8))
        try await until { session.lastCommand?.text == "sleep 0.5 &" && session.activity == .running }
        session.send(Array("print DRAFT_SURVIVED".utf8))
        try await Task.sleep(for: .milliseconds(750))
        XCTAssertTrue(session.needsQuitConfirmation, "Job exit cannot authorize discarding a typed draft")
        session.send(Array("\n".utf8))
        try await until { session.lastCommand?.text == "print DRAFT_SURVIVED" && session.activity == .idle }
    }

    func testMetadataAndUserHooksPreserveExitStatus() async throws {
        let (session, root) = try fixture(rc: """
        precmd() { print -r -- USER_STATUS:$?; }
        user_before() { print USER_PREEXEC; }
        user_prompt() { print -r -- ARRAY_STATUS:$?; }
        preexec_functions=(user_before)
        precmd_functions=(user_prompt)
        """)
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        var output = ""
        session.onOutput = { output += String(decoding: $0, as: UTF8.self) }
        try await until { session.activity == .idle }
        session.send(Array("false\n".utf8))
        try await until { session.lastCommand?.text == "false" }
        XCTAssertEqual(session.lastCommand?.exitStatus, 1)
        XCTAssertTrue(output.contains("USER_STATUS:1"))
        XCTAssertTrue(output.contains("ARRAY_STATUS:1"))
        XCTAssertTrue(output.contains("USER_PREEXEC"))
        // A builtin, with no output, must still produce a completion event.
        session.send(Array("cd /tmp\n".utf8))
        try await until { session.lastCommand?.text == "cd /tmp" }
        XCTAssertEqual(session.lastCommand?.exitStatus, 0)
        XCTAssertEqual(session.currentDirectory, "/tmp")
        session.send(Array("print -r -- RESULT:$?\n".utf8))
        try await until { output.contains("RESULT:0\r\n") && session.activity == .idle }
        XCTAssertFalse(session.needsQuitConfirmation)
    }

    func testActivityTransitionsAndWaitingInput() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        let identity = session.identity
        session.send(Array("read answer\n".utf8))
        XCTAssertTrue(session.needsQuitConfirmation, "Input invalidates a stale idle classification immediately")
        try await until { session.currentCommand == "read answer" }
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(session.activity, .running, "Silence and input waits remain running")
        session.send(Array("hello\n".utf8))
        try await until { session.lastCommand?.text == "read answer" && session.activity == .idle }
        session.send(Array("sleep 1 &\n".utf8))
        try await until { session.lastCommand?.text == "sleep 1 &" }
        XCTAssertEqual(session.activity, .running, "A prompt with background work is not idle")
        try await until { session.activity == .idle }
        XCTAssertEqual(session.identity, identity)
        session.send(Array("sleep 30\n".utf8))
        try await until { session.currentCommand == "sleep 30" }
        session.send([26]) // Ctrl-Z
        try await until { session.lastCommand?.text == "sleep 30" }
        XCTAssertEqual(session.activity, .running, "Suspended work prevents idle classification")
        session.send(Array("kill %1; wait\n".utf8))
        try await until { session.activity == .idle }
    }

    func testNestedShellExecAndMissingIntegration() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        session.send(Array("zsh -f\n".utf8))
        try await until { session.currentCommand == "zsh -f" }
        XCTAssertTrue(session.needsQuitConfirmation)
        let identity = session.identity
        session.send(Array("exit\n".utf8))
        try await until { session.activity == .idle }
        XCTAssertEqual(session.identity, identity)
        session.send(Array("exec sleep 30\n".utf8))
        try await until { session.currentCommand == "exec sleep 30" }
        XCTAssertTrue(session.needsQuitConfirmation)
        session.stop()
        try await until { session.isShutdownComplete }
        let (missing, missingRoot) = try fixture(integration: false)
        defer { missing.stop(); try? FileManager.default.removeItem(at: missingRoot) }
        try await until { missing.activity == .uncertain }
        XCTAssertTrue(missing.needsQuitConfirmation)
        XCTAssertTrue(missing.activityExplanation.contains("kept alive"))
    }

    func testTransitionTableAndUnavailableHooks() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        let transitions: [(String, ShellActivity, Int32)] = [
            (":", .idle, 0),
            ("false", .idle, 1),
            ("print text | cat >/dev/null", .idle, 0),
            ("sleep 30 &", .running, 0),
            ("disown", .idle, 0)
        ]
        var detached: Int32 = 0
        for (command, expected, result) in transitions {
            session.send(Array((command + "\n").utf8))
            try await until { session.lastCommand?.text == command }
            XCTAssertEqual(session.activity, expected, command)
            XCTAssertEqual(session.lastCommand?.exitStatus, result, command)
            if command == "sleep 30 &" {
                let file = root.appendingPathComponent("background")
                session.send(Array("print $! > '\(file.path)'\n".utf8))
                try await until { FileManager.default.fileExists(atPath: file.path) && session.lastCommand?.text.hasPrefix("print $!") == true }
                detached = Int32(try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
            }
        }
        defer { if detached > 0 { kill(detached, SIGKILL) } }
        session.send(Array("precmd_functions=()\n".utf8))
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertTrue(session.needsQuitConfirmation, "Missing completion hook never becomes idle by silence")
        session.send(Array("true\n".utf8))
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertNotEqual(session.activity, .idle)
    }

    func testHangupProtectionAndDaemonSurvive() async throws {
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        let protectedFile = root.appendingPathComponent("protected")
        session.send(Array("/usr/bin/nohup /bin/sleep 30 </dev/null >/dev/null 2>&1 & print $! > '\(protectedFile.path)'\n".utf8))
        try await until { FileManager.default.fileExists(atPath: protectedFile.path) && session.activity == .running && session.lastCommand != nil }
        let protected = Int32(try String(contentsOf: protectedFile, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
        defer { kill(protected, SIGKILL) }
        let daemonFile = root.appendingPathComponent("daemon")
        let script = root.appendingPathComponent("daemon.py")
        try """
        import os
        if os.fork():
            os._exit(0)
        os.setsid()
        if os.fork():
            os._exit(0)
        fd = os.open('/dev/null', os.O_RDWR)
        for stream in (0, 1, 2):
            os.dup2(fd, stream)
        with open("\(daemonFile.path)", 'w') as output:
            output.write(str(os.getpid()))
        os.execl('/bin/sleep', 'sleep', '30')
        """.write(to: script, atomically: true, encoding: .utf8)
        session.send(Array("/usr/bin/python3 '\(script.path)'\n".utf8))
        try await until { FileManager.default.fileExists(atPath: daemonFile.path) && session.lastCommand?.text.contains("python3") == true }
        let daemon = Int32(try String(contentsOf: daemonFile, encoding: .utf8))!
        defer { kill(daemon, SIGKILL) }
        session.send(Array("kill -STOP %1\n".utf8))
        try await until { session.lastCommand?.text == "kill -STOP %1" && terminal_process_stopped(protected) != 0 }
        session.stop()
        try await until { session.isShutdownComplete }
        XCTAssertEqual(kill(protected, 0), 0, "Hangup-protected background work survives")
        XCTAssertEqual(kill(daemon, 0), 0, "Double-forked daemon in another session survives")
    }

    func testShutdownBackgroundAndSuspendedJobs() async throws {
        for suspended in [false, true] {
            let (session, root) = try fixture()
            defer { session.stop(); try? FileManager.default.removeItem(at: root) }
            try await until { session.activity == .idle }
            let file = root.appendingPathComponent("background")
            let pause = suspended ? "; kill -STOP $!" : ""
            session.send(Array("sleep 30 & print $! > '\(file.path)'\(pause)\n".utf8))
            try await until { FileManager.default.fileExists(atPath: file.path) && session.lastCommand != nil }
            let child = Int32(try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
            let stamp = terminal_process_identity(child)
            defer { kill(child, SIGKILL) }
            XCTAssertEqual(session.activity, .running)
            session.stop()
            try await until { session.isShutdownComplete && (kill(child, 0) == -1 || terminal_process_alive(child, stamp) == 0) }
        }
    }

    func testShutdownJobsAndDetachedSurvivors() async throws {
        for command in ["sleep 30", "sleep 30 | cat", "zsh -f -c 'sleep 30'"] {
            let (session, root) = try fixture()
            try await until { session.activity == .idle }
            let file = root.appendingPathComponent("job")
            session.send(Array("/bin/sh -c 'echo $$ > \"\(file.path)\"; exec \(command)'\n".utf8))
            try await until { FileManager.default.fileExists(atPath: file.path) }
            let child = Int32(try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
            let shell = session.pid
            session.stop()
            try await until { session.isShutdownComplete }
            try await until { kill(child, 0) == -1 }
            var status: Int32 = 0
            XCTAssertEqual(waitpid(shell, &status, WNOHANG), -1)
            XCTAssertEqual(errno, ECHILD)
            try? FileManager.default.removeItem(at: root)
        }
        let (session, root) = try fixture()
        defer { session.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { session.activity == .idle }
        let survivorFile = root.appendingPathComponent("survivor")
        session.send(Array("sleep 30 </dev/null >/dev/null 2>&1 & print $! > '\(survivorFile.path)'; disown\n".utf8))
        try await until { FileManager.default.fileExists(atPath: survivorFile.path) && session.activity == .idle }
        let survivor = Int32(try String(contentsOf: survivorFile, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines))!
        defer { kill(survivor, SIGKILL) }
        let unrelated = Process()
        unrelated.executableURL = URL(fileURLWithPath: "/bin/sleep")
        unrelated.arguments = ["30"]
        try unrelated.run()
        defer { unrelated.terminate(); unrelated.waitUntilExit() }
        session.stop()
        try await until { session.isShutdownComplete }
        XCTAssertEqual(kill(survivor, 0), 0, "Disowned independent work survives")
        XCTAssertTrue(unrelated.isRunning, "Unrelated terminal work is untouched")
    }
}
