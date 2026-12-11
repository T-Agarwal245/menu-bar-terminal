import Foundation
import Darwin
import CSQLite

public struct SavedSession: Codable, Sendable, Equatable {
    public var id: UUID
    public var directory: String
    public var title: String
    public var result: Int32?
    public var updated: Date
    public var starred: Bool = false
    public var expiry: Date?
    public var deletedAt: Date?
    public var deleteAfter: Date?
    public var remainingRetention: TimeInterval?
    public var isRecentlyDeleted: Bool { deletedAt != nil }
    public var archived: Bool
    public var snapshot: Data
    public var searchableText: String
    public var draft: EditableDraft?
    public var archiveEligible: Bool
    public init(id: UUID, directory: String, title: String, result: Int32?, archived: Bool,
                snapshot: Data, searchableText: String, archiveEligible: Bool? = nil, draft: EditableDraft? = nil) {
        self.id = id; self.directory = directory; self.title = title; self.result = result
        self.updated = Date(); self.archived = archived; self.snapshot = snapshot
        self.searchableText = searchableText
        self.draft = draft
        self.archiveEligible = archiveEligible ?? (result != nil || (draft?.isValid == true && draft?.text.isEmpty == false))
    }
}

/// Confined to a serial worker, including initialization, file encoding and fsync.
public final class TranscriptStore: @unchecked Sendable {
    public enum FailurePoint: Sendable { case beforeFile, afterFile, beforeCommit, cleanup, diskFull }
    public struct StoreError: LocalizedError {
        public let message: String
        public init(message: String) { self.message = message }
        public var errorDescription: String? { message }
    }
    public let root: URL
    private var db: OpaquePointer?
    public static let retention: TimeInterval = 604800
    public static let recoveryWindow: TimeInterval = 1800
    let now: () -> Date
    /// Fault injection is configured only by the store's serial owner.
    public var failAt: FailurePoint?
    public init(root: URL, now: @escaping () -> Date = Date.init) throws {
        self.now = now
        self.root = root
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        // SQLite and its journal inherit private permissions even during creation.
        let database = root.appendingPathComponent("sessions.sqlite")
        let fd = Darwin.open(database.path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        fchmod(fd, 0o600); Darwin.close(fd)
        guard sqlite3_open(database.path, &db) == SQLITE_OK else {
            let failure = error()
            sqlite3_close(db); db = nil
            throw failure
        }
        do {
            try execute("PRAGMA journal_mode=DELETE; PRAGMA synchronous=FULL; PRAGMA fullfsync=ON;")
            // A menu bar app stays resident: cap the page cache at 512 KiB (default
            // 2 MiB) and keep memory-mapped I/O off, so the database never grows
            // the app's footprint beyond what a query needs.
            try execute("PRAGMA cache_size=-512; PRAGMA mmap_size=0;")
            var version: Int32 = 0
            let statement = try prepare("PRAGMA user_version")
            if sqlite3_step(statement) == SQLITE_ROW { version = sqlite3_column_int(statement, 0) }
            sqlite3_finalize(statement)
            guard version <= 6 else { throw StoreError(message: "Session storage was created by a newer app.") }
            try execute("BEGIN IMMEDIATE")
            do {
                try execute("""
                CREATE TABLE IF NOT EXISTS sessions (
                  id TEXT PRIMARY KEY, file TEXT NOT NULL, directory TEXT NOT NULL, title TEXT NOT NULL,
                  result INTEGER, updated REAL NOT NULL, archived INTEGER NOT NULL, text TEXT NOT NULL,
                  starred INTEGER NOT NULL DEFAULT 0, draft TEXT, deadline REAL,
                  eligible INTEGER NOT NULL DEFAULT 0);
                CREATE TABLE IF NOT EXISTS garbage (file TEXT PRIMARY KEY);
                """)
                if version == 1 {
                    try execute("ALTER TABLE sessions ADD COLUMN eligible INTEGER NOT NULL DEFAULT 0")
                    // Version 1 checkpoints have completed-command results. Older retained
                    // history may instead carry both a command and its retained text.
                    try execute("UPDATE sessions SET eligible=1 WHERE result IS NOT NULL OR (title<>'' AND text<>'')")
                }
                if version < 4 {
                    let migration = try prepare("UPDATE sessions SET deadline=CASE WHEN starred=0 THEN ? ELSE NULL END WHERE archived=1 AND eligible=1")
                    sqlite3_bind_double(migration, 1, now().addingTimeInterval(Self.retention).timeIntervalSinceReferenceDate)
                    defer { sqlite3_finalize(migration) }
                    try step(migration)
                }
                if version < 5 {
                    let columns = try prepare("PRAGMA table_info(sessions)")
                    var names = Set<String>()
                    while sqlite3_step(columns) == SQLITE_ROW { names.insert(text(columns, 1)) }
                    sqlite3_finalize(columns)
                    for name in ["deleted_at", "delete_after", "remaining_retention"] where !names.contains(name) {
                        try execute("ALTER TABLE sessions ADD COLUMN \(name) REAL")
                    }
                }
                try execute("CREATE INDEX IF NOT EXISTS archive_expiry ON sessions(deadline) WHERE archived=1 AND eligible=1 AND starred=0")
                try execute("CREATE INDEX IF NOT EXISTS recovery_expiry ON sessions(delete_after) WHERE deleted_at IS NOT NULL")
                // Durable tombstones prevent delayed saves or Star actions resurrecting purged identities.
                try execute("CREATE TABLE IF NOT EXISTS removed_sessions(id TEXT PRIMARY KEY)")
                try execute("CREATE TABLE IF NOT EXISTS session_stars(id TEXT PRIMARY KEY, starred INTEGER NOT NULL)")
                try execute("CREATE TABLE IF NOT EXISTS active_sessions(id TEXT PRIMARY KEY)")
                try createSearchIndex(migrate: version < 6)
                try execute("PRAGMA user_version=6; COMMIT")
            } catch { try? execute("ROLLBACK"); throw error }
            try reconcile()
        } catch { sqlite3_close(db); db = nil; throw error }
    }
    deinit { sqlite3_close(db) }
    private func error() -> StoreError { StoreError(message: db.map { String(cString: sqlite3_errmsg($0)) } ?? "Could not open session storage.") }
    func execute(_ sql: String) throws {
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw error() }
    }
    func prepare(_ sql: String) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { throw error() }
        return statement
    }
    func bind(_ value: String, _ index: Int32, _ statement: OpaquePointer) {
        value.withCString { pointer in
            _ = sqlite3_bind_text(statement, index, pointer, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
    }
    func step(_ statement: OpaquePointer) throws {
        guard sqlite3_step(statement) == SQLITE_DONE else { throw error() }
    }
    func text(_ statement: OpaquePointer, _ index: Int32) -> String {
        sqlite3_column_text(statement, index).map { String(cString: $0) } ?? ""
    }
    private func fault(_ point: FailurePoint) throws {
        if failAt == point { throw StoreError(message: "Injected storage failure: \(point)") }
    }
    private func syncDirectory() throws {
        let fd = Darwin.open(root.path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        defer { Darwin.close(fd) }
        guard fsync(fd) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
    }
    public func save(_ value: SavedSession) throws {
        // A capture queued before deletion has no authority to replace recovery state.
        guard try isWritable(id: value.id) else { return }
        if let draft = value.draft, !draft.isValid { throw CocoaError(.fileReadCorruptFile) }
        guard value.archiveEligible else {
            try discardUnusedCheckpoint(id: value.id)
            return
        }
        if failAt == .diskFull { throw POSIXError(.ENOSPC) }
        try fault(.beforeFile)
        let file = "\(value.id.uuidString)-\(UUID().uuidString).snapshot"
        let url = root.appendingPathComponent(file)
        var published = false
        defer { if !published { try? FileManager.default.removeItem(at: url) } }
        let fd = Darwin.open(url.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        do {
            try value.snapshot.withUnsafeBytes { bytes in
                var offset = 0
                while offset < bytes.count {
                    let n = Darwin.write(fd, bytes.baseAddress!.advanced(by: offset), bytes.count - offset)
                    if n < 0 && errno == EINTR { continue }
                    guard n > 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
                    offset += n
                }
            }
            guard fcntl(fd, F_FULLFSYNC) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
            Darwin.close(fd)
        } catch { Darwin.close(fd); try? FileManager.default.removeItem(at: url); throw error }
        try syncDirectory()
        try fault(.afterFile)
        try execute("BEGIN IMMEDIATE")
        do {
            try requireWritable(id: value.id)
            let old = try prepare("INSERT OR IGNORE INTO garbage SELECT file FROM sessions WHERE id=?")
            bind(value.id.uuidString, 1, old)
            defer { sqlite3_finalize(old) }
            try step(old)
            let write = try prepare("""
            INSERT INTO sessions(id,file,directory,title,result,updated,archived,text,eligible,draft,starred,deadline) VALUES(?,?,?,?,?,?,?,?,?,?,COALESCE((SELECT starred FROM session_stars WHERE id=?),?),?)
            ON CONFLICT(id) DO UPDATE SET file=excluded.file,directory=excluded.directory,title=excluded.title,
            result=excluded.result,updated=excluded.updated,archived=excluded.archived,text=excluded.text,eligible=excluded.eligible,draft=excluded.draft,
            deadline=CASE WHEN sessions.starred=1 OR excluded.archived=0 THEN NULL ELSE excluded.deadline END
            """)
            defer { sqlite3_finalize(write) }
            bind(value.id.uuidString, 1, write); bind(file, 2, write); bind(value.directory, 3, write)
            bind(value.title, 4, write)
            if let result = value.result { sqlite3_bind_int(write, 5, result) } else { sqlite3_bind_null(write, 5) }
            sqlite3_bind_double(write, 6, value.updated.timeIntervalSinceReferenceDate)
            sqlite3_bind_int(write, 7, value.archived ? 1 : 0)
            bind(value.searchableText, 8, write)
            sqlite3_bind_int(write, 9, value.archiveEligible ? 1 : 0)
            if let draft = value.draft {
                bind(String(decoding: try JSONEncoder().encode(draft), as: UTF8.self), 10, write)
            } else { sqlite3_bind_null(write, 10) }
            bind(value.id.uuidString, 11, write)
            sqlite3_bind_int(write, 12, value.starred ? 1 : 0)
            if value.archived { sqlite3_bind_double(write, 13, now().addingTimeInterval(Self.retention).timeIntervalSinceReferenceDate) }
            else { sqlite3_bind_null(write, 13) }
            try step(write)
            try indexSearchText(value)
            // New inserts also respect authoritative protection set before a first save.
            let protection = try prepare("UPDATE sessions SET deadline=NULL WHERE id=? AND starred=1")
            defer { sqlite3_finalize(protection) }
            bind(value.id.uuidString, 1, protection); try step(protection)
            try fault(.beforeCommit)
            try execute("COMMIT")
            published = true
        } catch { try? execute("ROLLBACK"); throw error }
        // Cleanup failure is retryable; the newly committed save is already durable.
        try? reconcile()
    }
    public func loadAll(includeSnapshots: Bool = true) throws -> [SavedSession] {
        try read(includeSnapshots: includeSnapshots)
    }
    func read(includeSnapshots: Bool, id: UUID? = nil) throws -> [SavedSession] {
        let retainedText = includeSnapshots ? "text" : "''"
        let filter = id == nil ? "" : " WHERE id=?"
        let query = try prepare("SELECT id,file,directory,title,result,updated,archived,\(retainedText),eligible,draft,starred,deadline,deleted_at,delete_after,remaining_retention FROM sessions\(filter) ORDER BY updated DESC")
        if let id { bind(id.uuidString, 1, query) }
        defer { sqlite3_finalize(query) }
        var values: [SavedSession] = []
        while true {
            let status = sqlite3_step(query)
            if status == SQLITE_DONE { break }
            guard status == SQLITE_ROW, let id = UUID(uuidString: text(query, 0)) else { throw error() }
            let snapshot = includeSnapshots ? try Data(contentsOf: root.appendingPathComponent(text(query, 1))) : Data()
            var value = SavedSession(id: id, directory: text(query, 2), title: text(query, 3),
                result: sqlite3_column_type(query, 4) == SQLITE_NULL ? nil : sqlite3_column_int(query, 4),
                archived: sqlite3_column_int(query, 6) != 0, snapshot: snapshot, searchableText: text(query, 7), archiveEligible: sqlite3_column_int(query, 8) != 0)
            if includeSnapshots, sqlite3_column_type(query, 9) != SQLITE_NULL {
                value.draft = try JSONDecoder().decode(EditableDraft.self, from: Data(text(query, 9).utf8))
                guard value.draft?.isValid == true else { throw CocoaError(.fileReadCorruptFile) }
            }
            value.starred = sqlite3_column_int(query, 10) != 0
            if sqlite3_column_type(query, 11) != SQLITE_NULL { value.expiry = Date(timeIntervalSinceReferenceDate: sqlite3_column_double(query, 11)) }
            if sqlite3_column_type(query, 12) != SQLITE_NULL { value.deletedAt = Date(timeIntervalSinceReferenceDate: sqlite3_column_double(query, 12)) }
            if sqlite3_column_type(query, 13) != SQLITE_NULL { value.deleteAfter = Date(timeIntervalSinceReferenceDate: sqlite3_column_double(query, 13)) }
            if sqlite3_column_type(query, 14) != SQLITE_NULL { value.remainingRetention = sqlite3_column_double(query, 14) }
            value.updated = Date(timeIntervalSinceReferenceDate: sqlite3_column_double(query, 5)); values.append(value)
        }
        return values
    }
    public func load(id: UUID) throws -> SavedSession {
        guard let value = try read(includeSnapshots: true, id: id).first else {
            throw StoreError(message: "The selected session is no longer available.")
        }
        return value
    }
    public func archive(id: UUID) throws {
        var value = try load(id: id)
        value.archived = true
        value.updated = now()
        try save(value)
    }
    /// Eligibility is independent of title, rendered text, and recovery archival flags.
    public func discardUnusedCheckpoint(id: UUID) throws {
        try execute("BEGIN IMMEDIATE")
        do {
            let flag = try prepare("DELETE FROM session_stars WHERE id=? AND NOT EXISTS(SELECT 1 FROM sessions WHERE id=? AND eligible=1)")
            defer { sqlite3_finalize(flag) }
            bind(id.uuidString, 1, flag); bind(id.uuidString, 2, flag); try step(flag)
            for sql in ["INSERT OR IGNORE INTO garbage SELECT file FROM sessions WHERE id=? AND eligible=0",
                        "DELETE FROM sessions WHERE id=? AND eligible=0"] {
                let statement = try prepare(sql)
                defer { sqlite3_finalize(statement) }
                bind(id.uuidString, 1, statement); try step(statement)
            }
            try fault(.beforeCommit)
            try execute("COMMIT")
        } catch { try? execute("ROLLBACK"); throw error }
        try? reconcile()
    }
    public func recoverInterruptedSessions() throws {
        try execute("BEGIN IMMEDIATE")
        do {
            try execute("INSERT OR IGNORE INTO garbage SELECT file FROM sessions WHERE eligible=0")
            try execute("DELETE FROM sessions WHERE eligible=0")
            try execute("DELETE FROM session_stars WHERE id NOT IN (SELECT id FROM sessions)")
            try execute("UPDATE sessions SET archived=1, deadline=CASE WHEN starred=0 THEN \(now().addingTimeInterval(Self.retention).timeIntervalSinceReferenceDate) ELSE NULL END WHERE eligible=1 AND deleted_at IS NULL AND (archived=0 OR id IN (SELECT id FROM active_sessions))")
            try execute("DELETE FROM active_sessions; DELETE FROM inspection_sessions")
            try fault(.beforeCommit)
            try execute("COMMIT")
        } catch { try? execute("ROLLBACK"); throw error }
        try? reconcile()
    }

    public func setStar(id: UUID, starred: Bool, requireArchive: Bool = false) throws {
        try execute("BEGIN IMMEDIATE")
        do {
            try requireWritable(id: id)
            if requireArchive {
                let check = try prepare("SELECT 1 FROM sessions WHERE id=? AND archived=1 AND eligible=1")
                defer { sqlite3_finalize(check) }
                bind(id.uuidString, 1, check)
                guard sqlite3_step(check) == SQLITE_ROW else { throw StoreError(message: "The selected session is no longer available.") }
            }
            let flag = try prepare("INSERT INTO session_stars(id,starred) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET starred=excluded.starred")
            defer { sqlite3_finalize(flag) }
            bind(id.uuidString, 1, flag); sqlite3_bind_int(flag, 2, starred ? 1 : 0); try step(flag)
            let update = try prepare("UPDATE sessions SET starred=?,deadline=? WHERE id=?")
            defer { sqlite3_finalize(update) }
            sqlite3_bind_int(update, 1, starred ? 1 : 0)
            if starred { sqlite3_bind_null(update, 2) }
            else { sqlite3_bind_double(update, 2, now().addingTimeInterval(Self.retention).timeIntervalSinceReferenceDate) }
            bind(id.uuidString, 3, update); try step(update)
            try fault(.beforeCommit); try execute("COMMIT")
        } catch { try? execute("ROLLBACK"); throw error }
    }
    public func protectArchive(id: UUID) throws -> SavedSession {
        try execute("BEGIN IMMEDIATE")
        do {
            let value = try load(id: id)
            guard value.archived, value.archiveEligible, !value.isRecentlyDeleted, value.starred || value.expiry.map({ $0 > now() }) != false else {
                throw StoreError(message: "The selected session has expired or is unavailable.")
            }
            let statement = try prepare("INSERT OR IGNORE INTO active_sessions VALUES(?)")
            defer { sqlite3_finalize(statement) }
            bind(id.uuidString, 1, statement); try step(statement)
            try fault(.beforeCommit); try execute("COMMIT")
            return value
        } catch { try? execute("ROLLBACK"); throw error }
    }
    public func releaseArchive(id: UUID) throws {
        let statement = try prepare("DELETE FROM active_sessions WHERE id=?")
        defer { sqlite3_finalize(statement) }
        bind(id.uuidString, 1, statement); try step(statement)
    }
    private var expiryEligibility: String {
        "archived=1 AND eligible=1 AND starred=0 AND deleted_at IS NULL AND NOT EXISTS(SELECT 1 FROM active_sessions a WHERE a.id=sessions.id) AND NOT EXISTS(SELECT 1 FROM inspection_sessions i WHERE i.id=sessions.id)"
    }
    private var recoveryEligibility: String {
        "archived=1 AND eligible=1 AND starred=0 AND deleted_at IS NOT NULL AND NOT EXISTS(SELECT 1 FROM active_sessions a WHERE a.id=sessions.id) AND NOT EXISTS(SELECT 1 FROM inspection_sessions i WHERE i.id=sessions.id)"
    }
    private func isWritable(id: UUID) throws -> Bool {
        let check = try prepare("SELECT 1 FROM removed_sessions WHERE id=? UNION ALL SELECT 1 FROM sessions WHERE id=? AND deleted_at IS NOT NULL")
        defer { sqlite3_finalize(check) }
        bind(id.uuidString, 1, check); bind(id.uuidString, 2, check)
        let status = sqlite3_step(check)
        if status == SQLITE_ROW { return false }
        guard status == SQLITE_DONE else { throw error() }
        return true
    }
    private func requireWritable(id: UUID) throws {
        guard try isWritable(id: id) else {
            throw StoreError(message: "Restore this session from Recently deleted before changing it, if it is still available.")
        }
    }
    func transaction<T>(_ body: () throws -> T) throws -> T {
        try execute("BEGIN IMMEDIATE")
        do {
            let result = try body()
            try fault(.beforeCommit); try execute("COMMIT")
            try? reconcile()
            return result
        } catch { try? execute("ROLLBACK"); throw error }
    }
    public func nextExpiry() throws -> Date? {
        let statement = try prepare("SELECT MIN(due) FROM (SELECT deadline AS due FROM sessions WHERE \(expiryEligibility) UNION ALL SELECT delete_after AS due FROM sessions WHERE \(recoveryEligibility))")
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else { throw error() }
        return sqlite3_column_type(statement, 0) == SQLITE_NULL ? nil : Date(timeIntervalSinceReferenceDate: sqlite3_column_double(statement, 0))
    }
    @discardableResult public func expireArchives() throws -> Int {
        let time = now()
        guard let deadline = try nextExpiry(), deadline <= time else { return 0 }
        return try transaction {
            try removeRows(where: "(\(expiryEligibility) AND deadline<=?1) OR (\(recoveryEligibility) AND delete_after<=?1)", deadline: time)
        }
    }
    public func deleteArchive(id: UUID) throws {
        try transaction {
            guard let value = try read(includeSnapshots: false, id: id).first else {
                throw StoreError(message: "The selected session is no longer available.")
            }
            guard value.archived, value.archiveEligible, !value.starred, !value.isRecentlyDeleted else {
                throw StoreError(message: "The session is protected or no longer available.")
            }
            let time = now()
            if value.expiry.map({ $0 <= time }) == true {
                guard try removeRows(where: "id=? AND \(expiryEligibility)", id: id) > 0 else {
                    throw StoreError(message: "The session is currently open.")
                }
            } else {
                guard try moveToRecovery(where: "id=?3 AND \(expiryEligibility)", time: time, id: id) > 0 else {
                    throw StoreError(message: "The session is protected or no longer available.")
                }
            }
        }
    }
    /// Capture each remaining duration and one common action time without rewriting snapshots.
    private func moveToRecovery(where predicate: String, time: Date, id: UUID? = nil) throws -> Int {
        let statement = try prepare("UPDATE sessions SET deleted_at=?1, delete_after=?2, remaining_retention=MAX(0,deadline-?1), deadline=NULL WHERE \(predicate) AND deadline>?1")
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_double(statement, 1, time.timeIntervalSinceReferenceDate)
        sqlite3_bind_double(statement, 2, (time + Self.recoveryWindow).timeIntervalSinceReferenceDate)
        if let id { bind(id.uuidString, 3, statement) }
        try step(statement)
        return Int(sqlite3_changes(db))
    }
    public func restoreArchive(id: UUID) throws {
        let restored = try transaction {
            let time = now()
            guard let value = try read(includeSnapshots: false, id: id).first else {
                throw StoreError(message: "The selected recovery item is no longer available.")
            }
            guard value.isRecentlyDeleted, let due = value.deleteAfter else {
                throw StoreError(message: "The selected recovery item is no longer available.")
            }
            if due <= time {
                _ = try removeRows(where: "id=? AND \(recoveryEligibility)", id: id)
                return false
            }
            let statement = try prepare("UPDATE sessions SET deadline=?1+remaining_retention, deleted_at=NULL, delete_after=NULL, remaining_retention=NULL WHERE id=?2 AND \(recoveryEligibility)")
            defer { sqlite3_finalize(statement) }
            sqlite3_bind_double(statement, 1, time.timeIntervalSinceReferenceDate); bind(id.uuidString, 2, statement)
            try step(statement)
            return sqlite3_changes(db) > 0
        }
        guard restored else { throw StoreError(message: "The recovery window has ended; this session is no longer available.") }
    }
    public func purgeArchive(id: UUID) throws {
        let count = try transaction { try removeRows(where: "id=? AND \(recoveryEligibility)", id: id) }
        guard count > 0 else { throw StoreError(message: "The selected recovery item is no longer available.") }
    }
    public func purgeRecentlyDeleted() throws {
        _ = try transaction { try removeRows(where: recoveryEligibility) }
    }
    public func deleteAllArchives(recoverable: Bool) throws {
        try transaction {
            let time = now()
            _ = try removeRows(where: "\(expiryEligibility) AND deadline<=?", deadline: time)
            if recoverable { _ = try moveToRecovery(where: expiryEligibility, time: time) }
            else { _ = try removeRows(where: expiryEligibility) }
        }
    }
    public func discardSession(id: UUID) throws {
        // The caller freezes input and drains queued saves before this transaction.
        // Active protection prevents archive actions, while explicit discard may end its own live session.
        try transaction {
            let flag = try prepare("SELECT starred FROM session_stars WHERE id=? UNION ALL SELECT starred FROM sessions WHERE id=?")
            defer { sqlite3_finalize(flag) }
            bind(id.uuidString, 1, flag); bind(id.uuidString, 2, flag)
            while sqlite3_step(flag) == SQLITE_ROW {
                if sqlite3_column_int(flag, 0) != 0 { throw StoreError(message: "Unstar this session before discarding it.") }
            }
            _ = try removeRows(where: "id=? AND starred=0 AND deleted_at IS NULL", id: id)
        }
    }
    /// Called only inside the transaction that validates the final deletion scope.
    @discardableResult private func removeRows(where predicate: String, id: UUID? = nil, deadline: Date? = nil) throws -> Int {
        var count = 0
        for sql in ["INSERT OR IGNORE INTO garbage SELECT file FROM sessions WHERE \(predicate)",
                    "INSERT OR IGNORE INTO removed_sessions SELECT id FROM sessions WHERE \(predicate)",
                    "DELETE FROM session_stars WHERE id IN (SELECT id FROM sessions WHERE \(predicate))",
                    "DELETE FROM sessions WHERE \(predicate)"] {
            let statement = try prepare(sql)
            defer { sqlite3_finalize(statement) }
            if let id { bind(id.uuidString, 1, statement) }
            if let deadline { sqlite3_bind_double(statement, 1, deadline.timeIntervalSinceReferenceDate) }
            try step(statement)
            count = Int(sqlite3_changes(db))
        }
        return count
    }

    public func retryPendingCleanup() throws {
        let statement = try prepare("SELECT 1 FROM garbage LIMIT 1")
        let pending = sqlite3_step(statement) == SQLITE_ROW
        sqlite3_finalize(statement)
        if pending { try reconcile() }
    }
    public func reconcile() throws {
        try fault(.cleanup)
        let query = try prepare("SELECT file FROM sessions")
        defer { sqlite3_finalize(query) }
        var referenced = Set<String>()
        while true {
            let status = sqlite3_step(query)
            if status == SQLITE_DONE { break }
            guard status == SQLITE_ROW else { throw error() }
            referenced.insert(text(query, 0))
        }
        for url in try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
            where url.pathExtension == "snapshot" && !referenced.contains(url.lastPathComponent) {
            try FileManager.default.removeItem(at: url)
        }
        try execute("DELETE FROM garbage")
    }
}
