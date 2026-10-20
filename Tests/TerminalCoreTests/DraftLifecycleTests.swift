import XCTest
import AppKit
import PopupUI
import TerminalCore

@MainActor final class DraftLifecycleTests: XCTestCase {
    private final class Clock { var now: TimeInterval = 0 }
    private func until(_ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(8)
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), "Draft lifecycle condition timed out", file: file, line: line)
    }
    private func fixture() -> (TerminalAdapter, URL, Clock) {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("draft-check-\(UUID())")
        let clock = Clock()
        let adapter = TerminalAdapter(draftNow: { clock.now })
        adapter.persistence = SessionPersistence(root: root)
        adapter.openTerminal()
        return (adapter, root, clock)
    }
    private func typeDraft(_ adapter: TerminalAdapter, _ text: String = "print DRAFT_UNEXECUTED") async throws {
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("\u{1b}[200~" + text + "\u{1b}[201~")
        try await until { adapter.session.promptInputEmpty == false && adapter.session.activity == .idle }
    }
    func testFreshDraftTimeoutHistoryRestoreAndSameIdentityRearchive() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        let text = "print 'draft héllo\n世界'"
        try await typeDraft(adapter, text)
        adapter.send("\u{2}\u{2}")
        try await until { adapter.session.activity == .idle }
        let expected = try await adapter.session.captureDraft()
        let logical = adapter.logicalIdentity
        let pid = adapter.session.pid
        adapter.saveOnHide()
        clock.now = 299; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.session.pid, pid)
        adapter.hideTerminalView() // History browsing does not cancel grace.
        clock.now = 300; adapter.reconcileDraftDeadline()
        try await until { adapter.dismissalPhase == .closed }
        let target = try await adapter.persistence!.loadArchive(logical)
        XCTAssertEqual(target.0.draft, expected)
        XCTAssertNil(target.0.result)
        XCTAssertTrue(target.0.archiveEligible)
        let recovered = try TranscriptStore(root: root)
        try recovered.recoverInterruptedSessions()
        XCTAssertEqual(try recovered.load(id: logical).draft, expected)
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == false && adapter.session.activity == .idle }
        let restored = try await adapter.session.captureDraft()
        XCTAssertEqual(restored, expected)
        XCTAssertNil(adapter.session.lastCommand)
        XCTAssertEqual(adapter.displayText.components(separatedBy: "draft héllo").count - 1, 1)
        adapter.openTerminal(); adapter.saveOnHide()
        clock.now = 600; adapter.reconcileDraftDeadline()
        try await until { adapter.dismissalPhase == .closed }
        let sessions = try await adapter.persistence!.savedSessions()
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions.first?.id, logical)
        XCTAssertEqual(sessions.first?.draft, expected)
    }
    func testReturnRestartsGraceAndKeepIdleOverridesWake() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter)
        let pid = adapter.session.pid
        adapter.saveOnHide(); clock.now = 240; adapter.openTerminal()
        clock.now = 500; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.session.pid, pid)
        adapter.saveOnHide(); clock.now = 799; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.dismissalPhase, .ready)
        adapter.keepIdle = true
        clock.now = 1000; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.session.pid, pid)
        adapter.keepIdle = false
        clock.now = 1500; adapter.reconcileDraftDeadline() // wake reconciliation
        try await until { adapter.dismissalPhase == .closed }
    }
    func testDraftSaveFailureKeepsInputAndCanEnableKeepIdle() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter)
        let identity = adapter.session.identity
        await adapter.persistence!.injectFailure(.diskFull)
        adapter.saveOnHide(); clock.now = 300; adapter.reconcileDraftDeadline()
        try await until { adapter.failedDismissal == identity }
        XCTAssertGreaterThan(adapter.session.pid, 0)
        let draft = try await adapter.session.captureDraft()
        XCTAssertEqual(draft.text, "print DRAFT_UNEXECUTED")
        await adapter.resolveDismissalFailure(.keepIdle, identity: identity)
        XCTAssertTrue(adapter.keepIdle)
        XCTAssertEqual(adapter.session.identity, identity)
    }
    func testDraftSwitchAndActiveSwitchExcludePartialWork() async throws {
        let (adapter, root, _) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("print TARGET_ARCHIVE\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        let targetID = adapter.logicalIdentity
        adapter.saveOnHide()
        try await until { adapter.dismissalPhase == .closed }
        let target = try await adapter.persistence!.loadArchive(targetID)
        adapter.openTerminal()
        try await typeDraft(adapter)
        let sourceID = adapter.logicalIdentity
        adapter.keepIdle = true
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == true }
        XCTAssertFalse(adapter.keepIdle)
        let source = try await adapter.persistence!.loadArchive(sourceID)
        XCTAssertEqual(source.0.draft?.text, "print DRAFT_UNEXECUTED")
        adapter.send("print COMPLETE_BEFORE_SWITCH\n")
        try await until { adapter.session.lastCommand?.text == "print COMPLETE_BEFORE_SWITCH" && adapter.session.promptInputEmpty == true }
        try await adapter.persistence!.flush()
        adapter.send("print PARTIAL_MUST_NOT_SAVE; sleep 30\n")
        try await until { adapter.session.currentCommand != nil }
        try await adapter.switchArchive(to: source, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == false }
        let saved = try await adapter.persistence!.loadArchive(targetID)
        XCTAssertTrue(saved.1.retainedText.contains("COMPLETE_BEFORE_SWITCH"))
        XCTAssertFalse(saved.1.retainedText.contains("PARTIAL_MUST_NOT_SAVE"))
        XCTAssertNil(saved.0.draft)
    }
    func testReturnDuringDraftCaptureCancelsRetirement() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter)
        let pid = adapter.session.pid
        adapter.saveOnHide(); clock.now = 300; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.dismissalPhase, .saving)
        adapter.openTerminal()
        try await until { adapter.dismissalPhase == .ready }
        XCTAssertEqual(adapter.session.pid, pid)
        let draft = try await adapter.session.captureDraft()
        XCTAssertEqual(draft.text, "print DRAFT_UNEXECUTED")
    }
    func testRetryFailedDraftShellLaunchRestoresOnce() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter)
        let id = adapter.logicalIdentity
        adapter.saveOnHide(); clock.now = 300; adapter.reconcileDraftDeadline()
        try await until { adapter.dismissalPhase == .closed }
        let target = try await adapter.persistence!.loadArchive(id)
        adapter.launchSession = { throw CocoaError(.executableNotLoadable) }
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        XCTAssertNotNil(adapter.lastError)
        adapter.launchSession = nil
        adapter.start()
        try await until { adapter.session.promptInputEmpty == false && adapter.session.activity == .idle }
        let draft = try await adapter.session.captureDraft()
        XCTAssertEqual(draft, target.0.draft)
        XCTAssertNil(adapter.session.lastCommand)
        XCTAssertEqual(adapter.displayText.components(separatedBy: "DRAFT_UNEXECUTED").count - 1, 1)
    }

    func testReturnDuringDraftShutdownStartsFreshAfterCommittedArchive() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter)
        let id = adapter.logicalIdentity
        let identity = adapter.session.identity
        adapter.saveOnHide(); clock.now = 300; adapter.reconcileDraftDeadline()
        try await until { adapter.dismissalPhase == .closing || adapter.dismissalPhase == .closed }
        adapter.openTerminal()
        try await until { adapter.session.identity != identity && adapter.session.promptInputEmpty == true }
        let target = try await adapter.persistence!.loadArchive(id)
        XCTAssertEqual(target.0.draft?.text, "print DRAFT_UNEXECUTED")
        XCTAssertNil(adapter.session.lastCommand)
    }
    func testUnreliableIdleCaptureBlocksSwitchAndPreservesSource() async throws {
        let (adapter, root, _) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row]())
        let metadata = SavedSession(id: UUID(), directory: root.path, title: "target", result: 0,
            archived: true, snapshot: try snapshot.encoded(), searchableText: "")
        let store = try TranscriptStore(root: root)
        try store.save(metadata)
        let target = try await adapter.persistence!.loadArchive(metadata.id)
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("zle -F $__mbt_request_fd\n")
        try await until { adapter.session.lastCommand != nil && adapter.session.promptInputEmpty == true }
        try await typeDraft(adapter)
        let identity = adapter.session.identity
        let pid = adapter.session.pid
        do {
            try await adapter.switchArchive(to: target, expectedIdentity: identity)
            XCTFail("Unreliable capture must block the idle-draft switch")
        } catch {
            XCTAssertEqual(adapter.session.identity, identity)
            XCTAssertEqual(adapter.session.pid, pid)
            XCTAssertFalse(adapter.isReplacing)
            XCTAssertFalse(adapter.isSavingTransition)
            XCTAssertTrue(adapter.displayText.contains("DRAFT_UNEXECUTED"))
        }
    }

    func testRunningWorkAndExplicitExitInvalidateOldDeadline() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await typeDraft(adapter, "sleep 30")
        adapter.saveOnHide()
        adapter.send("\n")
        try await until { adapter.session.currentCommand == "sleep 30" }
        clock.now = 600; adapter.reconcileDraftDeadline()
        XCTAssertGreaterThan(adapter.session.pid, 0)
        adapter.send("\u{3}")
        try await until { adapter.session.promptInputEmpty == true }
        try await typeDraft(adapter, "exit")
        adapter.saveOnHide()
        let identity = adapter.session.identity
        adapter.send("\n")
        try await until { adapter.session.identity != identity && adapter.session.promptInputEmpty == true }
        let replacement = adapter.session.identity
        clock.now = 1200; adapter.reconcileDraftDeadline()
        XCTAssertEqual(adapter.session.identity, replacement)
        XCTAssertGreaterThan(adapter.session.pid, 0)
    }
}
