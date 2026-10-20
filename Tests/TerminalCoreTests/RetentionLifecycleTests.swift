import XCTest
import AppKit
import PopupUI
import TerminalCore

@MainActor final class RetentionLifecycleTests: XCTestCase {
    private final class Clock: @unchecked Sendable {
        private let lock = NSLock()
        private var value = Date()
        func now() -> Date { lock.lock(); defer { lock.unlock() }; return value }
        func advance(_ interval: TimeInterval) { lock.lock(); defer { lock.unlock() }; value += interval }
    }
    private func until(_ predicate: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let deadline = ContinuousClock.now + .seconds(8)
        while !predicate(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertTrue(predicate(), file: file, line: line)
    }
    private func fixture() -> (TerminalAdapter, URL, Clock) {
        _ = NSApplication.shared
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("retention-live-\(UUID())")
        let clock = Clock(), adapter = TerminalAdapter()
        adapter.persistence = SessionPersistence(root: root, now: { clock.now() })
        adapter.openTerminal()
        return (adapter, root, clock)
    }
    private func complete(_ adapter: TerminalAdapter, _ text: String = "print SAVED_CONTENT") async throws {
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send(text + "\n")
        try await until { adapter.session.lastCommand?.text == text && adapter.session.promptInputEmpty == true }
        try await adapter.persistence!.flush()
    }
    func testQueuedPersistenceCapturesCannotOverwriteStar() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("queued-star-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = SessionPersistence(root: root), id = UUID()
        let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row]())
        let original = SavedSession(id: id, directory: "/tmp", title: "old save", result: 0,
                                   archived: true, snapshot: Data(), searchableText: "")
        persistence.checkpointSaved(original, snapshot: snapshot, archived: true)
        try await persistence.setStar(id, starred: true)
        // Both the first in-flight capture and a later stale coalesced tail are unstarred.
        persistence.checkpointSaved(original, snapshot: snapshot, archived: true)
        try await persistence.flush()
        let value = try await persistence.loadArchive(id)
        XCTAssertTrue(value.0.starred); XCTAssertNil(value.0.expiry)
        do { try await persistence.deleteArchive(id); XCTFail("Queued writes cannot remove Star") } catch {}
    }
    func testStarCoversQueuedCompletionExitAndResumedSession() async throws {
        let (adapter, root, _) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await complete(adapter)
        let id = adapter.logicalIdentity
        try await adapter.setStar(true)
        adapter.keepIdle = true
        let identity = adapter.session.identity
        adapter.send("exit\n")
        try await until { adapter.session.identity != identity && adapter.session.promptInputEmpty == true && !adapter.isReplacing }
        XCTAssertFalse(adapter.starred); XCTAssertFalse(adapter.keepIdle)
        let target = try await adapter.persistence!.loadArchive(id)
        XCTAssertTrue(target.0.starred); XCTAssertNil(target.0.expiry)
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == true }
        XCTAssertTrue(adapter.starred)
        do { try await adapter.closeWithoutSaving(); XCTFail("Star must prevent discard") } catch {}
        XCTAssertEqual(adapter.logicalIdentity, id)
        try await adapter.setStar(false)
        try await complete(adapter, "print EXTENDED_CONTENT")
        adapter.send("sleep 30\n")
        try await until { adapter.session.currentCommand == "sleep 30" }
        let oldPID = adapter.session.pid
        try await adapter.closeWithoutSaving()
        try await until { adapter.session.promptInputEmpty == true && adapter.session.pid != oldPID }
        let history = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertFalse(history.contains { $0.id == id })
        XCTAssertFalse(adapter.starred)
    }
    func testStarBeforeFirstCompletionSurvivesAndUnusedStarCreatesNoHistory() async throws {
        let (adapter, root, _) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await until { adapter.session.promptInputEmpty == true }
        try await adapter.setStar(true)
        adapter.replaceSession()
        let emptyID = adapter.logicalIdentity
        try await until { !adapter.isReplacing && adapter.logicalIdentity != emptyID && adapter.session.promptInputEmpty == true }
        XCTAssertFalse(adapter.starred)
        let emptyHistory = try await adapter.persistence!.history(excluding: adapter.logicalIdentity)
        XCTAssertTrue(emptyHistory.isEmpty)
        try await adapter.setStar(true)
        try await complete(adapter)
        let id = adapter.logicalIdentity
        adapter.replaceSession()
        try await until { !adapter.isReplacing && adapter.logicalIdentity != id && adapter.session.promptInputEmpty == true }
        let target = try await adapter.persistence!.loadArchive(id)
        XCTAssertTrue(target.0.starred)
    }
    func testReopenBeforeExpiryRemainsProtectedDuringRunningWorkAndFailureReleases() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await complete(adapter)
        let id = adapter.logicalIdentity
        adapter.replaceSession()
        try await until { !adapter.isReplacing && adapter.logicalIdentity != id && adapter.session.promptInputEmpty == true }
        let target = try await adapter.persistence!.loadArchive(id)
        clock.advance(TranscriptStore.retention - 1)
        try await adapter.switchArchive(to: target, expectedIdentity: adapter.session.identity)
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("sleep 30\n")
        try await until { adapter.session.currentCommand == "sleep 30" }
        clock.advance(2)
        _ = try await adapter.persistence!.reconcileRetention()
        let stable = await adapter.persistence!.stableSave(id)
        XCTAssertNotNil(stable)
        XCTAssertEqual(adapter.logicalIdentity, id)
        try await adapter.closeWithoutSaving()
        try await until { adapter.session.promptInputEmpty == true }
        // Target protection is released when source preservation fails.
        try await complete(adapter, "print SECOND_TARGET")
        let second = adapter.logicalIdentity
        adapter.replaceSession()
        try await until { !adapter.isReplacing && adapter.logicalIdentity != second && adapter.session.promptInputEmpty == true }
        let secondTarget = try await adapter.persistence!.loadArchive(second)
        try await complete(adapter, "print SOURCE_REMAINS")
        let source = adapter.session.identity
        await adapter.persistence!.injectFailure(.beforeFile)
        do { try await adapter.switchArchive(to: secondTarget, expectedIdentity: source); XCTFail("Must fail source save") } catch {}
        XCTAssertEqual(adapter.session.identity, source)
        await adapter.persistence!.injectFailure(nil)
        clock.advance(TranscriptStore.retention + 1)
        _ = try await adapter.persistence!.reconcileRetention()
        let removed = await adapter.persistence!.stableSave(second)
        XCTAssertNil(removed)
    }
    func testRemovedTargetDoesNotTouchSourceAndNormalQuitKeepsStar() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await complete(adapter)
        let id = adapter.logicalIdentity
        adapter.replaceSession()
        try await until { !adapter.isReplacing && adapter.logicalIdentity != id && adapter.session.promptInputEmpty == true }
        let target = try await adapter.persistence!.loadArchive(id)
        clock.advance(TranscriptStore.retention + 1)
        _ = try await adapter.persistence!.reconcileRetention()
        let source = adapter.session.identity, pid = adapter.session.pid
        do { try await adapter.switchArchive(to: target, expectedIdentity: source); XCTFail("Target gone") } catch {}
        XCTAssertEqual(adapter.session.identity, source); XCTAssertEqual(adapter.session.pid, pid)
        try await adapter.setStar(true)
        try await complete(adapter, "print QUIT_CHECKPOINT")
        adapter.send("print PARTIAL_EXCLUDED; sleep 30\n")
        try await until { adapter.session.currentCommand != nil }
        try await adapter.prepareQuit()
        let saved = await adapter.persistence!.stableSave(adapter.logicalIdentity)
        XCTAssertEqual(saved?.starred, true)
        XCTAssertFalse(saved?.searchableText.contains("PARTIAL_EXCLUDED") ?? true)
    }
    func testRecoveryRestoreAndStaleActivationLeaveRunningWorkAndDraftUntouched() async throws {
        let (adapter, root, clock) = fixture()
        defer { adapter.stop(); try? FileManager.default.removeItem(at: root) }
        try await complete(adapter)
        let id = adapter.logicalIdentity
        adapter.replaceSession()
        try await until { !adapter.isReplacing && adapter.logicalIdentity != id && adapter.session.promptInputEmpty == true }
        let persistence = adapter.persistence!
        let target = try await persistence.loadArchive(id)
        clock.advance(TranscriptStore.retention - 3600)
        try await persistence.deleteArchive(id)
        let contents = try await persistence.historyContents(excluding: adapter.logicalIdentity)
        XCTAssertTrue(contents.archives.isEmpty)
        XCTAssertEqual(contents.recentlyDeleted.map(\.id), [id])
        do { _ = try await persistence.loadArchive(id); XCTFail("Recovery cannot be activated") } catch {}
        adapter.send("sleep 30\n")
        try await until { adapter.session.currentCommand == "sleep 30" }
        let identity = adapter.session.identity, pid = adapter.session.pid
        do { try await adapter.switchArchive(to: target, expectedIdentity: identity); XCTFail("Stale target cannot open") } catch {}
        XCTAssertEqual(adapter.session.identity, identity)
        clock.advance(600)
        try await persistence.restoreArchive(id)
        let restored = try await persistence.loadArchive(id)
        XCTAssertEqual(restored.0.updated, target.0.updated)
        XCTAssertEqual(restored.0.expiry, clock.now() + 3600)
        XCTAssertEqual(restored.1, target.1)
        XCTAssertEqual(adapter.session.identity, identity)
        XCTAssertEqual(adapter.session.pid, pid)
        XCTAssertEqual(adapter.session.currentCommand, "sleep 30")
        adapter.send("\u{3}")
        try await until { adapter.session.promptInputEmpty == true }
        adapter.send("unfinished draft")
        try await until { adapter.session.promptInputEmpty == false }
        let display = adapter.displayText
        try await persistence.deleteArchive(id)
        try await persistence.restoreArchive(id)
        XCTAssertEqual(adapter.session.identity, identity)
        XCTAssertEqual(adapter.session.pid, pid)
        XCTAssertEqual(adapter.displayText, display)
        XCTAssertEqual(adapter.session.promptInputEmpty, false)
    }
    func testQueuedCapturesAndWakeCannotResurrectRecovery() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("queued-recovery-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let clock = Clock(), persistence = SessionPersistence(root: root, now: { clock.now() })
        let id = UUID(), snapshot = RenderedSnapshot(rows: [])
        let original = SavedSession(id: id, directory: "/tmp", title: "saved", result: 0,
                                    archived: true, snapshot: Data(), searchableText: "")
        persistence.checkpointSaved(original, snapshot: snapshot, archived: true)
        try await persistence.flush()
        try await persistence.deleteArchive(id)
        persistence.checkpointSaved(original, snapshot: snapshot, archived: true)
        try await persistence.flush()
        let recovery = try await persistence.historyContents(excluding: UUID())
        XCTAssertTrue(recovery.archives.isEmpty)
        XCTAssertEqual(recovery.recentlyDeleted.map(\.id), [id])
        let adapter = TerminalAdapter()
        defer { adapter.stop() }
        adapter.persistence = persistence
        try await until { adapter.deadlineScheduler.scheduledDelay != nil }
        XCTAssertLessThan(adapter.deadlineScheduler.scheduledDelay!, 1801)
        clock.advance(TranscriptStore.recoveryWindow)
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
        // The wake observer must drive reconciliation without a History read or extra timer.
        for _ in 0..<100 {
            if await persistence.stableSave(id) == nil { break }
            try await Task.sleep(for: .milliseconds(20))
        }
        let removed = await persistence.stableSave(id)
        XCTAssertNil(removed)
        persistence.checkpointSaved(original, snapshot: snapshot, archived: true)
        try await persistence.flush()
        let afterStale = await persistence.stableSave(id)
        XCTAssertNil(afterStale)
        do { try await persistence.restoreArchive(id); XCTFail("Overdue recovery cannot restore") } catch {}
    }

}
