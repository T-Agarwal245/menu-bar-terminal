import XCTest
import AppKit
import PopupUI
@testable import TerminalCore

@MainActor final class AwaitingInputTests: XCTestCase {
    private func until(_ message: String, _ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(8)
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), message, file: file, line: line)
    }

    private func withShell(_ body: (TerminalAdapter) async throws -> Void) async throws {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("awaiting-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try "PROMPT='TEST> '\n".write(to: root.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
        let adapter = TerminalAdapter()
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = root.path; env.removeValue(forKey: "ZDOTDIR")
        try adapter.session.start(environment: env, directory: root.path)
        do {
            try await until("Shell is ready") { adapter.session.promptInputEmpty == true }
            try await body(adapter)
        } catch { adapter.stop(); try? FileManager.default.removeItem(at: root); throw error }
        adapter.stop(); try? FileManager.default.removeItem(at: root)
    }

    /// Each prompt is recognised, answered, and stays cleared through silent work after it.
    private func checkPrompt(_ command: String, answer: String, file: StaticString = #filePath, line: UInt = #line) async throws {
        try await withShell { adapter in
            let session = adapter.session
            adapter.send(command + "; sleep 1.6\n")
            try await until("Prompt is recognised: \(command)", { session.isAwaitingInput }, file: file, line: line)
            XCTAssertTrue(adapter.statusText.hasPrefix("Waiting for your input"), file: file, line: line)
            adapter.send(answer)
            XCTAssertFalse(session.isAwaitingInput, "Answering clears at once", file: file, line: line)
            var returned = false
            while session.currentCommand != nil {
                returned = returned || session.isAwaitingInput
                try await Task.sleep(for: .milliseconds(20))
            }
            XCTAssertFalse(returned, "Silent work after the answer is not a prompt: \(command)", file: file, line: line)
        }
    }

    func testHiddenPassword() async throws { try await checkPrompt("printf 'Password:'; read -s x", answer: "hunter2\n") }
    func testYesNoOnUnfinishedLine() async throws { try await checkPrompt("printf 'Remove it? [y/N] '; read x", answer: "\n") }
    func testHomebrewStyleSingleKeyAfterNewline() async throws {
        try await checkPrompt("print '==> Do you want to proceed with the upgrade? [y/n]'; read -sk1 x", answer: "y")
    }

    func testPartialAnswerKeepsPromptAndASecondPromptIsRecognised() async throws {
        try await withShell { adapter in
            let session = adapter.session
            adapter.send("printf 'First? [y/N] '; read a; printf 'Second? [y/N] '; read b; sleep 30\n")
            try await until("First prompt") { session.isAwaitingInput }
            adapter.send("ye")
            try await Task.sleep(for: .milliseconds(300))
            XCTAssertTrue(session.isAwaitingInput, "A half-typed answer is still awaited")
            adapter.send("s\n")
            XCTAssertFalse(session.isAwaitingInput)
            try await until("Second prompt") { session.isAwaitingInput }
            adapter.send("\u{3}")
            try await until("Interrupt returns to idle") { session.activity == .idle }
            XCTAssertFalse(session.isAwaitingInput)
        }
    }

    func testCommandContinuingByItselfClearsPrompt() async throws {
        try await withShell { adapter in
            adapter.send("printf 'Continue? [y/N] '; read -t 2 x; while true; do print working; sleep 0.1; done\n")
            try await until("Prompt") { adapter.session.isAwaitingInput }
            try await until("Timed-out prompt clears while output keeps flowing") { !adapter.session.isAwaitingInput }
        }
    }

    func testOrdinaryWorkIsNotAPrompt() async throws {
        for command in ["sleep 30", "printf 'Compiling module... '; sleep 30", "printf 'Downloading 40%%'; sleep 30",
                        "print 'Finished step one'; sleep 30", "cat", "vim -u NONE -c 'call setline(1, \"Password:\")'",
                        "print 'Is this fine?' | less -+F -+X"] {
            try await withShell { adapter in
                adapter.send(command + "\n")
                try await until("Command starts") { adapter.session.currentCommand != nil }
                try await Task.sleep(for: .milliseconds(1_700))
                XCTAssertEqual(adapter.session.activity, .running, command)
                XCTAssertFalse(adapter.session.isAwaitingInput, command)
            }
        }
    }

    func testPromptText() {
        func found(_ line: String, _ mode: PromptInputMode = .line, above: String = "") -> Bool {
            PromptDetector.prompt(in: PromptContext(cursorLine: line, previousLine: above), mode: mode) != nil
        }
        for line in ["Overwrite existing file? ", "Proceed (yes/no)? ", "Is this ok [y/d/N]: ", "Enter your name: ",
                     "Are you sure you want to continue connecting (yes/no/[fingerprint])? "] { XCTAssertTrue(found(line), line) }
        XCTAssertTrue(found("[sudo] password for someone: ", .keys), "Remote prompt over ssh")
        XCTAssertTrue(found("", .keys, above: "Press RETURN/ENTER to continue or any other key to abort:"))
        for line in ["Linking: ", "Fetching https://example.com ", "100% [=====>]", "Tests (3/4)"] { XCTAssertFalse(found(line), line) }
        XCTAssertFalse(found(">>> ", .keys)); XCTAssertFalse(found("", above: "What changed?"))
    }
}
