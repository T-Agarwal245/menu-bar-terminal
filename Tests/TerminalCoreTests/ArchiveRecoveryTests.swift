import XCTest
import Foundation
import CSQLite
import TerminalCore

final class ArchiveRecoveryTests: XCTestCase {
    private final class Clock { var date = Date(timeIntervalSinceReferenceDate: 1_000_000) }
    private func root() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("recovery-\(UUID())") }
    private func archive() -> SavedSession {
        SavedSession(id: UUID(), directory: "/tmp", title: "print saved", result: 0, archived: true,
                     snapshot: Data("saved output".utf8), searchableText: "saved output",
                     draft: EditableDraft(text: "unfinished", cursor: 4))
    }
    func testRecoveryPausesRemainingRetentionAcrossRestartAndPreservesOriginalState() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive()
        var original: SavedSession!
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            try store.save(item); original = try store.load(id: item.id)
            clock.date += TranscriptStore.retention - 3600
            try store.deleteArchive(id: item.id)
            let deleted = try store.load(id: item.id)
            XCTAssertEqual(deleted.deletedAt, clock.date)
            XCTAssertEqual(deleted.deleteAfter, clock.date + 1800)
            XCTAssertEqual(deleted.remainingRetention, 3600)
            XCTAssertNil(deleted.expiry)
            XCTAssertEqual(deleted.snapshot, original.snapshot)
            XCTAssertEqual(try store.nextExpiry(), deleted.deleteAfter)
        }
        clock.date += 600
        let reopened = try TranscriptStore(root: path, now: { clock.date })
        try reopened.recoverInterruptedSessions()
        try reopened.restoreArchive(id: item.id)
        var expected = original!
        expected.expiry = clock.date + 3600
        XCTAssertEqual(try reopened.load(id: item.id), expected)
        clock.date += 3599
        XCTAssertEqual(try reopened.expireArchives(), 0)
        clock.date += 1
        XCTAssertEqual(try reopened.expireArchives(), 1)
    }
    func testRecoveryDeadlineExactBoundaryAndOverdueLaunchCleanup() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive(), other = archive()
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            try store.save(item); try store.save(other)
            try store.deleteArchive(id: item.id); try store.deleteArchive(id: other.id)
            clock.date += 1799
            XCTAssertEqual(try store.expireArchives(), 0)
            clock.date += 1
            XCTAssertThrowsError(try store.restoreArchive(id: item.id))
            XCTAssertThrowsError(try store.load(id: item.id))
        }
        clock.date += 200
        let reopened = try TranscriptStore(root: path, now: { clock.date })
        try reopened.recoverInterruptedSessions()
        XCTAssertEqual(try reopened.expireArchives(), 1)
        XCTAssertTrue(try reopened.loadAll().isEmpty)
        XCTAssertNil(try reopened.nextExpiry())
    }
    func testOrdinaryExpiryNeverEntersRecoveryIncludingStaleDeleteAndBulk() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive(), other = archive(), bulk = archive()
        let store = try TranscriptStore(root: path, now: { clock.date })
        for value in [item, other, bulk] { try store.save(value) }
        clock.date += TranscriptStore.retention
        try store.deleteArchive(id: item.id)
        XCTAssertThrowsError(try store.load(id: item.id))
        try store.deleteAllArchives(recoverable: true)
        XCTAssertTrue(try store.loadAll().isEmpty)
        XCTAssertThrowsError(try store.restoreArchive(id: bulk.id))
        try store.save(item) // A stale queued save cannot resurrect a purged identity.
        XCTAssertTrue(try store.loadAll().isEmpty)
    }
    func testTransactionRollbackStarActiveAndStaleActions() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive(), starred = archive(), active = archive()
        let store = try TranscriptStore(root: path, now: { clock.date })
        for value in [item, starred, active] { try store.save(value) }
        try store.setStar(id: starred.id, starred: true)
        _ = try store.protectArchive(id: active.id)
        XCTAssertThrowsError(try store.deleteArchive(id: starred.id))
        XCTAssertThrowsError(try store.deleteArchive(id: active.id))
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.deleteArchive(id: item.id))
        XCTAssertFalse(try store.load(id: item.id).isRecentlyDeleted)
        store.failAt = nil
        try store.deleteArchive(id: item.id)
        let deleted = try store.load(id: item.id)
        XCTAssertThrowsError(try store.setStar(id: item.id, starred: true))
        XCTAssertThrowsError(try store.setStar(id: item.id, starred: false, requireArchive: true))
        XCTAssertThrowsError(try store.protectArchive(id: item.id))
        try store.save(item)
        XCTAssertEqual(try store.load(id: item.id), deleted)
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.restoreArchive(id: item.id))
        XCTAssertEqual(try store.load(id: item.id), deleted)
        store.failAt = nil
        try store.restoreArchive(id: item.id)
        XCTAssertFalse(try store.load(id: item.id).isRecentlyDeleted)
    }
    func testBulkScopesCommonDeadlineAndIndividualRemainingRetention() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), existing = archive(), older = archive(), newer = archive(), starred = archive(), active = archive()
        let store = try TranscriptStore(root: path, now: { clock.date })
        try store.save(existing); try store.save(older)
        try store.deleteArchive(id: existing.id)
        let existingDeadline = try store.load(id: existing.id).deleteAfter
        clock.date += 100
        for item in [newer, starred, active] { try store.save(item) }
        try store.setStar(id: starred.id, starred: true)
        _ = try store.protectArchive(id: active.id)
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.deleteAllArchives(recoverable: true))
        XCTAssertFalse(try store.load(id: older.id).isRecentlyDeleted)
        store.failAt = nil
        try store.deleteAllArchives(recoverable: true)
        XCTAssertEqual(try store.load(id: existing.id).deleteAfter, existingDeadline)
        XCTAssertEqual(try store.load(id: older.id).deleteAfter, clock.date + 1800)
        XCTAssertEqual(try store.load(id: newer.id).deleteAfter, clock.date + 1800)
        XCTAssertEqual(try store.load(id: older.id).remainingRetention, TranscriptStore.retention - 100)
        XCTAssertEqual(try store.load(id: newer.id).remainingRetention, TranscriptStore.retention)
        XCTAssertFalse(try store.load(id: starred.id).isRecentlyDeleted)
        XCTAssertFalse(try store.load(id: active.id).isRecentlyDeleted)
        try store.deleteAllArchives(recoverable: false)
        XCTAssertEqual(try store.loadAll().count, 5) // Ordinary bulk deletion leaves recovery alone.
        try store.purgeRecentlyDeleted()
        XCTAssertEqual(Set(try store.loadAll().map(\.id)), Set([starred.id, active.id]))
        XCTAssertThrowsError(try store.purgeArchive(id: starred.id))
    }
    func testPermanentBulkAndPurgeFailuresPreserveProtectedAndOrdinaryContent() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), deleted = archive(), ordinary = archive(), star = archive()
        let store = try TranscriptStore(root: path, now: { clock.date })
        for item in [deleted, ordinary, star] { try store.save(item) }
        try store.deleteArchive(id: deleted.id)
        try store.setStar(id: star.id, starred: true)
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.purgeRecentlyDeleted())
        XCTAssertEqual(try store.loadAll().count, 3)
        store.failAt = nil
        try store.deleteAllArchives(recoverable: false)
        XCTAssertThrowsError(try store.load(id: ordinary.id))
        XCTAssertTrue(try store.load(id: star.id).starred)
        XCTAssertTrue(try store.load(id: deleted.id).isRecentlyDeleted)
        store.failAt = .cleanup
        try store.purgeArchive(id: deleted.id)
        XCTAssertThrowsError(try store.load(id: deleted.id))
        let snapshots = try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil).filter { $0.pathExtension == "snapshot" }
        XCTAssertEqual(snapshots.count, 2)
        store.failAt = nil
        try store.retryPendingCleanup()
        try store.save(deleted)
        XCTAssertThrowsError(try store.setStar(id: deleted.id, starred: true))
        XCTAssertEqual(try store.loadAll().map(\.id), [star.id])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil).filter { $0.pathExtension == "snapshot" }.count, 1)
    }
    func testVersionFourMigrationPreservesExpiryAndStarsWithoutRestartingRetention() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive(), star = archive()
        var expected: [SavedSession] = []
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            try store.save(item); try store.save(star); try store.setStar(id: star.id, starred: true)
            expected = try store.loadAll()
        }
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(path.appendingPathComponent("sessions.sqlite").path, &db), SQLITE_OK)
        // Recreate the predecessor schema, rather than only changing its version marker.
        let sql = """
        DROP INDEX recovery_expiry;
        ALTER TABLE sessions DROP COLUMN deleted_at;
        ALTER TABLE sessions DROP COLUMN delete_after;
        ALTER TABLE sessions DROP COLUMN remaining_retention;
        DROP TABLE removed_sessions;
        PRAGMA user_version=4;
        """
        XCTAssertEqual(sqlite3_exec(db, sql, nil, nil, nil), SQLITE_OK)
        sqlite3_close(db)
        clock.date += 86400
        do {
            let migrated = try TranscriptStore(root: path, now: { clock.date })
            XCTAssertEqual(try migrated.loadAll(), expected)
        }
        clock.date += 100
        let restarted = try TranscriptStore(root: path, now: { clock.date })
        XCTAssertEqual(try restarted.loadAll(), expected)
    }
}
