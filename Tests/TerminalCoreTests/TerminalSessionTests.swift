import XCTest
import Darwin
@testable import TerminalCore

@MainActor final class TerminalSessionTests: XCTestCase {
    private func waitUntil(_ predicate: () -> Bool, timeout: Duration = .seconds(5), file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + timeout
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), "PTY condition timed out", file: file, line: line)
    }

    func testStartupConfigurationInputResizeAndExit() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let home = root.appendingPathComponent("home")
        let config = root.appendingPathComponent("custom zsh")
        let redirected = root.appendingPathComponent("redirected")
        for directory in [home, config, redirected] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        defer { try? FileManager.default.removeItem(at: root) }
        let envFile = "export STARTUP_ORDER=env\nexport ZDOTDIR='\(redirected.path)'\n"
        let rcFile = "export STARTUP_ORDER=${STARTUP_ORDER}:rc\nalias fixture_alias='print ALIAS_WORKS'\nPROMPT='FIXTURE> '\n"
        try envFile.write(to: config.appendingPathComponent(".zshenv"), atomically: true, encoding: .utf8)
        try rcFile.write(to: redirected.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        let session = TerminalSession()
        defer { session.stop() }
        var output = ""
        var exits = 0
        session.onOutput = { output += String(decoding: $0, as: UTF8.self) }
        session.onExit = { _ in exits += 1 }
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = home.path
        env["ZDOTDIR"] = config.path
        try session.start(environment: env, directory: home.path, cols: 88, rows: 29)
        try await waitUntil { output.contains("FIXTURE> ") }
        let pid = session.pid
        session.send(Array("fixture_alias; print $STARTUP_ORDER; print -- $ZDOTDIR; stty size\n".utf8))
        try await waitUntil { output.contains("ALIAS_WORKS\r\n") && output.contains("env:rc\r\n") && output.contains("29 88\r\n") }
        XCTAssertTrue(output.contains(redirected.path))
        session.resize(cols: 101, rows: 35)
        session.send(Array("stty size\n".utf8))
        try await waitUntil { output.contains("35 101\r\n") }
        // A nested shell's exit must not emit an app-owned child-exit event.
        session.send(Array("zsh -f\n".utf8))
        try await Task.sleep(for: .milliseconds(150))
        session.send(Array("exit\nprint NESTED_RETURNED\n".utf8))
        try await waitUntil { output.contains("NESTED_RETURNED\r\n") }
        XCTAssertEqual(session.pid, pid)
        XCTAssertEqual(exits, 0)
        // zsh rejects the first exit with a live job, and keeps the same shell.
        session.send(Array("setopt CHECK_JOBS; sleep 30 &\n".utf8))
        try await Task.sleep(for: .milliseconds(150))
        session.send(Array("exit\n".utf8))
        try await waitUntil { output.contains("running jobs") }
        XCTAssertEqual(session.pid, pid)
        XCTAssertEqual(exits, 0)
        session.send(Array("kill %1; wait; print FINAL_OUTPUT; exit\n".utf8))
        try await waitUntil { exits == 1 }
        XCTAssertTrue(output.contains("FINAL_OUTPUT\r\n"))
        XCTAssertEqual(session.pid, 0)
        var status: Int32 = 0
        XCTAssertEqual(waitpid(pid, &status, WNOHANG), -1)
        XCTAssertEqual(errno, ECHILD, "Exit notification follows reaping")
        XCTAssertEqual(try String(contentsOf: config.appendingPathComponent(".zshenv"), encoding: .utf8), envFile)
        XCTAssertEqual(try String(contentsOf: redirected.appendingPathComponent(".zshrc"), encoding: .utf8), rcFile)
    }

    func testHomeStartupAndRepeatedShutdownReapsShellAndForegroundJob() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try "PROMPT='HOME_READY> '\n".write(to: root.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        for _ in 0..<4 {
            let session = TerminalSession()
            var env = ProcessInfo.processInfo.environment
            env["HOME"] = root.path
            env.removeValue(forKey: "ZDOTDIR")
            var output = ""
            var exited = false
            session.onOutput = { output += String(decoding: $0, as: UTF8.self) }
            session.onExit = { _ in exited = true }
            try session.start(environment: env, directory: root.path)
            try await waitUntil { output.contains("HOME_READY> ") }
            let pid = session.pid
            let jobFile = root.appendingPathComponent("job")
            session.send(Array("/bin/sh -c 'echo $$ > \"\(jobFile.path)\"; exec sleep 30'\n".utf8))
            // Creation precedes the shell's write; wait for the published PID, not
            // just the existence of a potentially empty file.
            var publishedPID: Int32?
            try await waitUntil {
                guard let text = try? String(contentsOf: jobFile, encoding: .utf8),
                      let pid = Int32(text.trimmingCharacters(in: .whitespacesAndNewlines)), pid > 0 else { return false }
                publishedPID = pid
                return true
            }
            let jobPID = try XCTUnwrap(publishedPID)
            session.stop()
            try await waitUntil { session.isShutdownComplete }
            XCTAssertEqual(session.pid, 0)
            var status: Int32 = 0
            XCTAssertEqual(waitpid(pid, &status, WNOHANG), -1)
            XCTAssertEqual(errno, ECHILD)
            try await waitUntil { kill(jobPID, 0) == -1 }
            XCTAssertFalse(exited, "Shutdown cannot notify the owner to restart")
            try FileManager.default.removeItem(at: jobFile)
        }
    }
}
