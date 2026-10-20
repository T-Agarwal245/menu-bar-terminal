import XCTest
import Foundation
import TerminalCore
import PopupUI
import CSQLite

final class TranscriptStoreTests: XCTestCase {
    private func root() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("transcript-store-\(UUID())") }
    private func value(id: UUID = UUID(), text: String = "old") throws -> SavedSession {
        let color = RenderedSnapshot.RGB(red: 12345, green: 45678, blue: 99)
        let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row(runs: [.init(text: text, foreground: color, background: color)], usedColumns: 3)])
        return SavedSession(id: id, directory: "/tmp", title: "print \(text)", result: 7, archived: false,
                            snapshot: try snapshot.encoded(), searchableText: snapshot.retainedText)
    }
    func testDraftOnlyRoundTripAndInterruptedCommitKeepTextCursorWithOutput() throws {
        for point: TranscriptStore.FailurePoint in [.beforeFile, .afterFile, .beforeCommit, .diskFull] {
            let path = root(); defer { try? FileManager.default.removeItem(at: path) }
            let store = try TranscriptStore(root: path)
            let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row]())
            var first = SavedSession(id: UUID(), directory: "/tmp", title: "", result: nil, archived: true,
                snapshot: try snapshot.encoded(), searchableText: "", draft: EditableDraft(text: "first\n世界", cursor: 3))
            XCTAssertTrue(first.archiveEligible)
            try store.save(first)
            first.expiry = try store.load(id: first.id).expiry
            var second = first
            second.draft = EditableDraft(text: "new draft", cursor: 8)
            second.snapshot = try value(text: "new output").snapshot
            store.failAt = point
            XCTAssertThrowsError(try store.save(second))
            XCTAssertEqual(try store.load(id: first.id), first)
            store.failAt = nil
            try store.recoverInterruptedSessions()
            XCTAssertEqual(try store.load(id: first.id).draft, first.draft)
            try store.save(second)
            second.expiry = try store.load(id: second.id).expiry
            XCTAssertEqual(try store.loadAll(), [second])
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "snapshot" }.count, 1)
        }
    }
    func testVersionTwoArchiveMigratesWithoutDraftAndNewDraftSurvivesRestart() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let first = try value()
        do { let store = try TranscriptStore(root: path); try store.save(first) }
        var database: OpaquePointer?
        XCTAssertEqual(sqlite3_open(path.appendingPathComponent("sessions.sqlite").path, &database), SQLITE_OK)
        XCTAssertEqual(sqlite3_exec(database, "PRAGMA user_version=2", nil, nil, nil), SQLITE_OK)
        sqlite3_close(database)
        do {
            let migrated = try TranscriptStore(root: path)
            XCTAssertEqual(try migrated.load(id: first.id), first)
            var updated = first
            updated.draft = EditableDraft(text: "never execute", cursor: 5)
            try migrated.save(updated)
        }
        let restored = try TranscriptStore(root: path).load(id: first.id)
        XCTAssertEqual(restored.draft, EditableDraft(text: "never execute", cursor: 5))
        XCTAssertEqual(restored.title, first.title)
    }

    func testPrivateVersionedRoundTripAndReplacement() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let first = try value()
        do {
            let store = try TranscriptStore(root: path)
            try store.save(first)
            XCTAssertEqual(try store.loadAll(), [first])
            let second = try value(id: first.id, text: "new")
            try store.save(second)
            XCTAssertEqual(try store.loadAll(), [second])
        }
        let restored = try TranscriptStore(root: path).loadAll()
        XCTAssertEqual(restored.count, 1)
        let snapshot = try RenderedSnapshot.decode(restored[0].snapshot)
        XCTAssertEqual(snapshot.rows[0].runs[0].foreground.red, 12345)
        XCTAssertEqual(snapshot.retainedText, "new")
        for url in try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil) {
            let mode = (try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as! NSNumber).intValue
            XCTAssertEqual(mode & 0o077, 0, url.lastPathComponent)
        }
    }
    func testFailedWritesKeepPreviousDurableGenerationAndReconcileOrphans() throws {
        for point: TranscriptStore.FailurePoint in [.beforeFile, .afterFile, .beforeCommit, .diskFull] {
            let path = root(); defer { try? FileManager.default.removeItem(at: path) }
            let first = try value()
            do {
                let store = try TranscriptStore(root: path)
                try store.save(first); store.failAt = point
                XCTAssertThrowsError(try store.save(value(id: first.id, text: "partial")))
                XCTAssertEqual(try store.loadAll(), [first])
            }
            let store = try TranscriptStore(root: path)
            XCTAssertEqual(try store.loadAll(), [first])
            let files = try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            XCTAssertEqual(files.filter { $0.pathExtension == "snapshot" }.count, 1)
        }
    }
    func testInterruptedCleanupIsRetriedOnRestart() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let first = try value(); let second = try value(id: first.id, text: "replacement")
        do {
            let store = try TranscriptStore(root: path); try store.save(first)
            store.failAt = .cleanup; try store.save(second)
            XCTAssertEqual(try store.loadAll(), [second])
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "snapshot" }.count, 2)
        }
        XCTAssertEqual(try TranscriptStore(root: path).loadAll(), [second])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "snapshot" }.count, 1)
    }
    func testMetadataBrowsingAndSelectedLoadAreIndependentOfOtherSnapshots() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        var first = try value(text: "first"); first.archived = true
        var second = try value(text: "second"); second.archived = true
        second.updated = first.updated.addingTimeInterval(1)
        try store.save(first); try store.save(second)
        second.expiry = try store.load(id: second.id).expiry
        let files = try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
        try FileManager.default.removeItem(at: files.first { $0.lastPathComponent.hasPrefix(first.id.uuidString) }!)
        let metadata = try store.loadAll(includeSnapshots: false)
        XCTAssertEqual(metadata.map(\.id), [second.id, first.id])
        XCTAssertTrue(metadata.allSatisfy { $0.snapshot.isEmpty })
        XCTAssertEqual(try store.load(id: second.id), second)
        XCTAssertThrowsError(try store.load(id: first.id))
        XCTAssertThrowsError(try store.load(id: UUID()))
    }
    func testArchivePreservesCompletedStateAndImmediatelyRemovesSupersededFile() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        let first = try value(); try store.save(first)
        try store.archive(id: first.id)
        let archived = try store.load(id: first.id)
        XCTAssertTrue(archived.archived)
        XCTAssertEqual(archived.snapshot, first.snapshot)
        XCTAssertEqual(archived.title, first.title)
        XCTAssertGreaterThan(archived.updated, first.updated)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "snapshot" }.count, 1)
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.archive(id: first.id))
        XCTAssertEqual(try store.load(id: first.id), archived)
    }
    private func sql(_ path: URL, _ sql: String) throws {
        var db: OpaquePointer?
        guard sqlite3_open(path.appendingPathComponent("sessions.sqlite").path, &db) == SQLITE_OK else {
            sqlite3_close(db); throw CocoaError(.fileWriteUnknown)
        }
        defer { sqlite3_close(db) }
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
            XCTFail(String(cString: sqlite3_errmsg(db))); throw CocoaError(.fileWriteUnknown)
        }
    }
    func testExplicitEligibilityRejectsEmptyAndPartialSavesWithoutSnapshotFiles() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        for archived in [false, true] {
            var unused = try value(text: "partial or startup output")
            unused.result = nil; unused.archived = archived; unused.archiveEligible = false
            // Even a nonempty title and visible output are insufficient evidence.
            try store.save(unused)
        }
        XCTAssertTrue(try store.loadAll().isEmpty)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "snapshot" }.isEmpty)
        var completed = try value(text: ""); completed.title = "true"
        try store.save(completed); try store.archive(id: completed.id)
        XCTAssertTrue(try store.load(id: completed.id).archiveEligible)
        XCTAssertTrue(try store.load(id: completed.id).archived)
    }
    func testUnusedCheckpointDisposalIgnoresArchivedFlagAndPreservesEligibleWork() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let store = try TranscriptStore(root: path)
        let completed = try value(text: "completed")
        var retained = try value(); retained.title = ""; retained.archived = true
        try store.save(completed); try store.save(retained)
        retained.expiry = try store.load(id: retained.id).expiry
        let unusedID = UUID()
        try Data().write(to: path.appendingPathComponent("unused.snapshot"))
        try sql(path, "INSERT INTO sessions(id,file,directory,title,updated,archived,text,eligible) VALUES('\(unusedID)','unused.snapshot','/tmp','draft is not evidence',0,1,'partial output',0)")
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try store.discardUnusedCheckpoint(id: unusedID))
        XCTAssertEqual(try store.loadAll().count, 3)
        store.failAt = nil
        for id in [unusedID, completed.id, retained.id] { try store.discardUnusedCheckpoint(id: id) }
        XCTAssertEqual(Set(try store.loadAll().map(\.id)), Set([completed.id, retained.id]))
        XCTAssertFalse(FileManager.default.fileExists(atPath: path.appendingPathComponent("unused.snapshot").path))
        XCTAssertEqual(try store.load(id: retained.id), retained)
    }
    func testVersionOneMigrationRecoversCompletedWorkButNotUnusedOrPartialCheckpoints() throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
        try sql(path, """
        CREATE TABLE sessions(id TEXT PRIMARY KEY,file TEXT NOT NULL,directory TEXT NOT NULL,title TEXT NOT NULL,
          result INTEGER,updated REAL NOT NULL,archived INTEGER NOT NULL,text TEXT NOT NULL,
          starred INTEGER NOT NULL DEFAULT 0,draft TEXT,deadline REAL);
        PRAGMA user_version=1;
        """)
        let completed = UUID(), retained = UUID()
        let fixtures: [(UUID, String, String, String, Int)] = [
            (completed, "true", "0", "", 0), (retained, "previous command", "NULL", "retained history", 1),
            (UUID(), "", "NULL", "", 0), (UUID(), "", "NULL", "", 1),
            (UUID(), "", "NULL", "unfinished first command output", 1),
            (UUID(), "title alone", "NULL", "", 0)]
        for (id, title, result, text, archived) in fixtures {
            let data = try value().snapshot
            try data.write(to: path.appendingPathComponent("\(id).snapshot"))
            try sql(path, "INSERT INTO sessions(id,file,directory,title,result,updated,archived,text) VALUES('\(id)','\(id).snapshot','/tmp','\(title)',\(result),0,\(archived),'\(text)')")
        }
        do {
            let store = try TranscriptStore(root: path)
            store.failAt = .beforeCommit
            XCTAssertThrowsError(try store.recoverInterruptedSessions())
            XCTAssertEqual(try store.loadAll().count, fixtures.count)
            store.failAt = nil; try store.recoverInterruptedSessions()
            let recovered = try store.loadAll()
            XCTAssertEqual(Set(recovered.map(\.id)), Set([completed, retained]))
            XCTAssertTrue(recovered.allSatisfy { $0.archiveEligible && $0.archived })
        }
        let restarted = try TranscriptStore(root: path)
        try restarted.recoverInterruptedSessions()
        XCTAssertEqual(Set(try restarted.loadAll().map(\.id)), Set([completed, retained]))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "snapshot" }.count, 2)
    }
    @MainActor func testIneligibleCheckpointsCannotQueueOrReappearAfterDisposal() async throws {
        let path = root(); defer { try? FileManager.default.removeItem(at: path) }
        let persistence = SessionPersistence(root: path)
        let id = UUID()
        let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row(runs: [])])
        let unused = SavedSession(id: id, directory: "/tmp", title: "not evidence of completed work", result: nil,
            archived: false, snapshot: Data(), searchableText: "partial output", archiveEligible: false)
        persistence.checkpoint(id: id, snapshot: snapshot, record: nil, directory: "/tmp", archived: true)
        persistence.checkpointSaved(unused, snapshot: snapshot, archived: true)
        XCTAssertFalse(persistence.hasUnsavedOutput)
        try await persistence.discardUnusedCheckpoint(id)
        persistence.retry()
        persistence.checkpoint(id: id, snapshot: snapshot, record: nil, directory: "/tmp", archived: true)
        try await persistence.flush()
        let records = try await persistence.savedSessions()
        XCTAssertTrue(records.isEmpty)
        XCTAssertEqual(persistence.successfulWrites, 0)
        XCTAssertEqual(persistence.capturedCompletions, 0)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(at: path, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "snapshot" }.isEmpty)
    }
    func testCodecBoundsVersionsAndControlSanitization() throws {
        let color = RenderedSnapshot.RGB(red: 1, green: 2, blue: 3)
        let snapshot = RenderedSnapshot(rows: (0..<2500).lazy.map {
            RenderedSnapshot.Row(runs: [.init(text: "row\($0)", foreground: color, background: color)], isWrapped: $0 == 2499)
        })
        let encoded = try snapshot.encoded()
        let decoded = try RenderedSnapshot.decode(encoded)
        XCTAssertEqual(decoded, snapshot); XCTAssertEqual(decoded.rows.count, 2000)
        XCTAssertFalse(decoded.retainedText.contains("row499\n"))
        let unknown = String(decoding: encoded, as: UTF8.self).replacingOccurrences(of: "\"version\":1", with: "\"version\":99")
        XCTAssertThrowsError(try RenderedSnapshot.decode(Data(unknown.utf8)))
    }
}
