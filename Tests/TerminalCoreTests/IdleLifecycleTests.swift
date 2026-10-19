import XCTest
import AppKit
import PopupUI
import TerminalCore

@MainActor final class IdleLifecycleTests: XCTestCase {
    private func until(_ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(8)
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), "Lifecycle condition timed out", file: file, line: line)
    }
    private func fixture() throws -> (TerminalAdapter, URL) {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("idle-check-\(UUID())")
        let adapter = TerminalAdapter()
        adapter.persistence = SessionPersistence(root: root)
        adapter.openTerminal()
        return (adapter, root)
    }
    func testArchiveRetiresLazilyAndKeepIdleResets() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("print IDLE_ARCHIVE\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        adapter.saveOnHide()
        try await until { adapter.dismissalPhase == .closed }
        XCTAssertEqual(adapter.session.pid, 0)
        let history = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertEqual(history.count, 1)
        adapter.openTerminal()
        try await until { adapter.session.promptInputEmpty == true }
        XCTAssertFalse(adapter.keepIdle)
        adapter.keepIdle = true
        let pid = adapter.session.pid
        adapter.saveOnHide()
        XCTAssertEqual(adapter.session.pid, pid)
        XCTAssertEqual(adapter.dismissalPhase, .ready)
    }
    func testDraftRetainsAndClearedDraftCanRetire() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("unsubmitted")
        try await until { adapter.session.promptInputEmpty == false }
        let pid = adapter.session.pid
        adapter.saveOnHide()
        XCTAssertEqual(adapter.session.pid, pid)
        XCTAssertTrue(adapter.session.needsQuitConfirmation)
        adapter.openTerminal()
        adapter.send("\u{15}")
        try await until { adapter.session.promptInputEmpty == true }
        adapter.saveOnHide()
        try await until { adapter.dismissalPhase == .closed }
        let history = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertTrue(history.isEmpty)
    }
    func testReopeningCancelsSavingRetirement() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("print REOPEN\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        let pid = adapter.session.pid
        adapter.saveOnHide()
        XCTAssertEqual(adapter.dismissalPhase, .saving)
        adapter.openTerminal()
        try await until { adapter.dismissalPhase == .ready }
        XCTAssertEqual(adapter.session.pid, pid)
    }
    func testHiddenCompletionRemainsUnreadAndLive() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("sleep 0.2; false\n")
        try await until { adapter.session.activity == .running }
        let pid = adapter.session.pid
        adapter.saveOnHide()
        try await until { adapter.unreadResult == 1 }
        try await adapter.persistence!.flush()
        XCTAssertEqual(adapter.session.pid, pid)
        adapter.hideTerminalView()
        XCTAssertEqual(adapter.unreadResult, 1)
        adapter.openTerminal()
        XCTAssertNil(adapter.unreadResult)
    }
    func testSaveFailureCanKeepIdleOrDiscardStableCheckpoint() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("print STABLE\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        try await adapter.persistence!.flush()
        let logical = adapter.logicalIdentity
        await adapter.persistence!.injectFailure(.diskFull)
        adapter.saveOnHide()
        try await until { adapter.failedDismissal != nil }
        let identity = adapter.session.identity
        await adapter.resolveDismissalFailure(.keepIdle, identity: identity)
        XCTAssertTrue(adapter.keepIdle)
        XCTAssertFalse(adapter.terminalVisible)
        adapter.keepIdle = false
        adapter.saveOnHide()
        try await until { adapter.failedDismissal != nil }
        await adapter.resolveDismissalFailure(.stableSave, identity: identity)
        XCTAssertEqual(adapter.failedDismissal, identity)
        XCTAssertGreaterThan(adapter.session.pid, 0)
        await adapter.resolveDismissalFailure(.discard, identity: identity)
        XCTAssertEqual(adapter.dismissalPhase, .closed)
        let saved = await adapter.persistence!.stableSave(logical)
        XCTAssertNotNil(saved)
    }
    func testExplicitExitOverridesKeepIdle() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.keepIdle = true
        let identity = adapter.session.identity
        adapter.send("print BEFORE_EXIT\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        adapter.send("exit\n")
        try await until { adapter.session.identity != identity && adapter.session.promptInputEmpty == true }
        XCTAssertFalse(adapter.keepIdle)
        let history = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertEqual(history.count, 1)
    }
    func testFailedFirstSaveDiscardsWithoutArchive() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        await adapter.persistence!.injectFailure(.diskFull)
        adapter.send("print FIRST\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        adapter.saveOnHide()
        try await until { adapter.failedDismissal != nil }
        let saved = await adapter.persistence!.stableSave(adapter.logicalIdentity)
        XCTAssertNil(saved)
        await adapter.resolveDismissalFailure(.discard, identity: adapter.session.identity)
        XCTAssertEqual(adapter.dismissalPhase, .closed)
        await adapter.persistence!.injectFailure(nil)
        let history = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertTrue(history.isEmpty)
    }

    func testArchiveCanOpenAfterRetirementWithoutDuplicateSource() async throws {
        let (adapter, root) = try fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("print HISTORY_AFTER_RETIREMENT\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        let logical = adapter.logicalIdentity
        adapter.saveOnHide()
        try await until { adapter.dismissalPhase == .closed }
        XCTAssertFalse(adapter.hasCompletedState)
        let target = try await adapter.persistence!.loadArchive(logical)
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == true }
        XCTAssertEqual(adapter.dismissalPhase, .ready)
        XCTAssertEqual(adapter.logicalIdentity, logical)
        let items = try await adapter.persistence!.savedSessions()
        XCTAssertEqual(items.count, 1)
    }

}
