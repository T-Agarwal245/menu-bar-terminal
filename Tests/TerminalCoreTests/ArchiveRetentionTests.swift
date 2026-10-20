import XCTest
import Foundation
import CSQLite
import TerminalCore
import PopupUI

final class ArchiveRetentionTests: XCTestCase {
    private final class Clock { var date = Date(timeIntervalSinceReferenceDate: 1_000_000) }
    private func root() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("retention-\(UUID())") }
    private func archive(_ id: UUID = UUID()) -> SavedSession {
        SavedSession(id: id, directory: "/tmp", title: "print hello", result: 0, archived: true,
                     snapshot: Data("output".utf8), searchableText: "output")
    }
    func testFixedDurationStarResetOrderingAndRestart() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), value = archive()
        let store = try TranscriptStore(root: path, now: { clock.date })
        try store.save(value)
        let order = try store.load(id: value.id).updated
        XCTAssertEqual(try store.nextExpiry(), clock.date.addingTimeInterval(168 * 3600))
        try store.setStar(id: value.id, starred: true)
        clock.date += 30 * 86400
        XCTAssertEqual(try store.expireArchives(), 0)
        XCTAssertThrowsError(try store.deleteArchive(id: value.id))
        XCTAssertThrowsError(try store.discardSession(id: value.id))
        XCTAssertNil(try store.nextExpiry())
        try store.setStar(id: value.id, starred: false)
        let first = clock.date + TranscriptStore.retention
        XCTAssertEqual(try store.load(id: value.id).expiry, first)
        clock.date += 200
        try store.setStar(id: value.id, starred: true)
        try store.setStar(id: value.id, starred: false)
        XCTAssertEqual(try store.load(id: value.id).expiry, clock.date + TranscriptStore.retention)
        XCTAssertEqual(try store.load(id: value.id).updated, order)
        let reopened = try TranscriptStore(root: path, now: { clock.date })
        XCTAssertEqual(try reopened.load(id: value.id).expiry, clock.date + TranscriptStore.retention)
        clock.date += TranscriptStore.retention - 1
        XCTAssertEqual(try store.expireArchives(), 0)
        clock.date += 1
        XCTAssertEqual(try store.expireArchives(), 1)
        XCTAssertTrue(try store.loadAll().isEmpty)
        XCTAssertThrowsError(try store.setStar(id: value.id, starred: true, requireArchive: true))
    }
    func testOldQueuedSaveCannotClearStarAndEmptyStarDoesNotCreateArchive() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        let queued = archive()
        try store.setStar(id: queued.id, starred: true)
        XCTAssertTrue(try store.loadAll().isEmpty)
        try store.save(queued)
        try store.save(queued)
        XCTAssertTrue(try store.load(id: queued.id).starred)
        XCTAssertNil(try store.load(id: queued.id).expiry)
        XCTAssertThrowsError(try store.deleteArchive(id: queued.id))
    }
    func testActivationProtectionEqualDeadlinesAndRelease() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock()
        let store = try TranscriptStore(root: path, now: { clock.date })
        let kept = archive(), expired = archive()
        try store.save(kept); try store.save(expired)
        clock.date += TranscriptStore.retention - 1
        _ = try store.protectArchive(id: kept.id)
        clock.date += 1
        XCTAssertEqual(try store.expireArchives(), 1)
        XCTAssertThrowsError(try store.deleteArchive(id: kept.id))
        XCTAssertNil(try store.nextExpiry())
        XCTAssertEqual(try store.load(id: kept.id).id, kept.id)
        try store.releaseArchive(id: kept.id)
        XCTAssertEqual(try store.expireArchives(), 1)
        XCTAssertThrowsError(try store.protectArchive(id: expired.id))
    }
    func testRearchiveRefreshesRetentionButLiveCheckpointCannotExpire() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock()
        let store = try TranscriptStore(root: path, now: { clock.date })
        var item = archive()
        try store.save(item)
        _ = try store.protectArchive(id: item.id)
        item.archived = false; try store.save(item)
        try store.releaseArchive(id: item.id)
        clock.date += 2 * TranscriptStore.retention
        XCTAssertEqual(try store.expireArchives(), 0)
        try store.archive(id: item.id)
        XCTAssertEqual(try store.load(id: item.id).expiry, clock.date + TranscriptStore.retention)
        XCTAssertEqual(try store.load(id: item.id).updated, clock.date)
    }
    func testMigrationGrantsFullPeriodOnceAndPreservesStars() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), old = archive(), starred = archive()
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            try store.save(old); try store.save(starred); try store.setStar(id: starred.id, starred: true)
        }
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(path.appendingPathComponent("sessions.sqlite").path, &db), SQLITE_OK)
        XCTAssertEqual(sqlite3_exec(db, "PRAGMA user_version=3; UPDATE sessions SET deadline=1", nil, nil, nil), SQLITE_OK)
        sqlite3_close(db)
        clock.date += 30 * 86400
        let migrationTime = clock.date
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            XCTAssertEqual(try store.load(id: old.id).expiry, migrationTime + TranscriptStore.retention)
            XCTAssertNil(try store.load(id: starred.id).expiry)
            XCTAssertTrue(try store.load(id: starred.id).starred)
        }
        clock.date += 3600
        let store = try TranscriptStore(root: path, now: { clock.date })
        XCTAssertEqual(try store.load(id: old.id).expiry, migrationTime + TranscriptStore.retention)
    }
    func testCleanupAndCommitFailuresAreRecoverable() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        let item = archive()
        try store.save(item)
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.deleteArchive(id: item.id))
        XCTAssertEqual(try store.load(id: item.id).snapshot, item.snapshot)
        store.failAt = nil
        try store.deleteArchive(id: item.id)
        store.failAt = .cleanup
        try store.purgeArchive(id: item.id)
        XCTAssertTrue(try store.loadAll().isEmpty)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil).filter { $0.pathExtension == "snapshot" }.count, 1)
        let recovered = try TranscriptStore(root: path)
        XCTAssertTrue(try recovered.loadAll().isEmpty)
        XCTAssertFalse(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil).contains { $0.pathExtension == "snapshot" })
    }
    func testStaleStarCannotReturnAfterUnstarAndHundredsExpireTogether() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock()
        let store = try TranscriptStore(root: path, now: { clock.date })
        var stale = archive()
        try store.save(stale); try store.setStar(id: stale.id, starred: true)
        stale.starred = true
        try store.setStar(id: stale.id, starred: false)
        try store.save(stale)
        XCTAssertFalse(try store.load(id: stale.id).starred)
        for _ in 0..<200 { try store.save(archive()) }
        clock.date += TranscriptStore.retention
        XCTAssertEqual(try store.expireArchives(), 201)
        XCTAssertNil(try store.nextExpiry())
    }
    func testInterruptedActivationRecoversAsNewArchiveInsteadOfExpiringLiveContent() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let clock = Clock(), item = archive()
        do {
            let store = try TranscriptStore(root: path, now: { clock.date })
            try store.save(item)
            _ = try store.protectArchive(id: item.id)
        }
        clock.date += TranscriptStore.retention + 100
        let store = try TranscriptStore(root: path, now: { clock.date })
        try store.recoverInterruptedSessions()
        XCTAssertEqual(try store.load(id: item.id).expiry, clock.date + TranscriptStore.retention)
        XCTAssertEqual(try store.expireArchives(), 0)
        XCTAssertEqual(try store.nextExpiry(), clock.date + TranscriptStore.retention)
    }
    func testStarFailureDoesNotClaimProtection() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path), item = archive()
        try store.save(item); store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.setStar(id: item.id, starred: true))
        XCTAssertFalse(try store.load(id: item.id).starred)
        XCTAssertNotNil(try store.load(id: item.id).expiry)
    }
}

@MainActor final class DeadlineSchedulerTests: XCTestCase {
    func testOneNearestWakeupAndCancel() async {
        let scheduler = DeadlineScheduler(), now = Date()
        scheduler.schedule(draftDelay: 300, archiveDate: now + 25, now: now)
        XCTAssertEqual(scheduler.scheduledDelay, 25)
        scheduler.schedule(draftDelay: 10, archiveDate: now + 25, now: now)
        XCTAssertEqual(scheduler.scheduledDelay, 10)
        scheduler.schedule(draftDelay: nil, archiveDate: nil, now: now)
        XCTAssertNil(scheduler.scheduledDelay)
    }
}
