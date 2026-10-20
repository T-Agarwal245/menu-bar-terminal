import Foundation
import Darwin
import CSQLite

public struct SavedSession: Codable, Sendable, Equatable {
    public var id: UUID
    public var directory: String
    public var title: String
    public var result: Int32?
    public var updated: Date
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
    /// Fault injection is configured only by the store's serial owner.
    public var failAt: FailurePoint?
    public init(root: URL) throws {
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
            var version: Int32 = 0
            let statement = try prepare("PRAGMA user_version")
            if sqlite3_step(statement) == SQLITE_ROW { version = sqlite3_column_int(statement, 0) }
            sqlite3_finalize(statement)
            guard version <= 3 else { throw StoreError(message: "Session storage was created by a newer app.") }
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
                try execute("PRAGMA user_version=3; COMMIT")
            } catch { try? execute("ROLLBACK"); throw error }
            try reconcile()
        } catch { sqlite3_close(db); db = nil; throw error }
    }
    deinit { sqlite3_close(db) }
    private func error() -> StoreError { StoreError(message: db.map { String(cString: sqlite3_errmsg($0)) } ?? "Could not open session storage.") }
    private func execute(_ sql: String) throws {
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw error() }
    }
    private func prepare(_ sql: String) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { throw error() }
        return statement
    }
    private func bind(_ value: String, _ index: Int32, _ statement: OpaquePointer) {
        value.withCString { pointer in
            _ = sqlite3_bind_text(statement, index, pointer, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
    }
    private func step(_ statement: OpaquePointer) throws {
        guard sqlite3_step(statement) == SQLITE_DONE else { throw error() }
    }
    private func text(_ statement: OpaquePointer, _ index: Int32) -> String {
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
            let old = try prepare("INSERT OR IGNORE INTO garbage SELECT file FROM sessions WHERE id=?")
            bind(value.id.uuidString, 1, old)
            defer { sqlite3_finalize(old) }
            try step(old)
            let write = try prepare("""
            INSERT INTO sessions(id,file,directory,title,result,updated,archived,text,eligible,draft) VALUES(?,?,?,?,?,?,?,?,?,?)
            ON CONFLICT(id) DO UPDATE SET file=excluded.file,directory=excluded.directory,title=excluded.title,
            result=excluded.result,updated=excluded.updated,archived=excluded.archived,text=excluded.text,eligible=excluded.eligible,draft=excluded.draft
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
            try step(write)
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
    private func read(includeSnapshots: Bool, id: UUID? = nil) throws -> [SavedSession] {
        let retainedText = includeSnapshots ? "text" : "''"
        let filter = id == nil ? "" : " WHERE id=?"
        let query = try prepare("SELECT id,file,directory,title,result,updated,archived,\(retainedText),eligible,draft FROM sessions\(filter) ORDER BY updated DESC")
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
        value.updated = Date()
        try save(value)
    }
    /// Eligibility is independent of title, rendered text, and recovery archival flags.
    public func discardUnusedCheckpoint(id: UUID) throws {
        try execute("BEGIN IMMEDIATE")
        do {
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
            try execute("UPDATE sessions SET archived=1 WHERE archived=0 AND eligible=1")
            try fault(.beforeCommit)
            try execute("COMMIT")
        } catch { try? execute("ROLLBACK"); throw error }
        try? reconcile()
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
