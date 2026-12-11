import Foundation
import CSQLite

extension TranscriptStore {
    func createSearchIndex(migrate: Bool) throws {
        try execute("""
        CREATE TABLE IF NOT EXISTS search_words(word TEXT PRIMARY KEY);
        CREATE TABLE IF NOT EXISTS search_chars(character TEXT, word TEXT, PRIMARY KEY(character,word));
        CREATE TABLE IF NOT EXISTS search_postings(session TEXT,word TEXT,position INTEGER,field INTEGER);
        CREATE INDEX IF NOT EXISTS search_postings_word ON search_postings(word,session);
        CREATE INDEX IF NOT EXISTS search_postings_session ON search_postings(session);
        CREATE TABLE IF NOT EXISTS inspection_sessions(id TEXT PRIMARY KEY);
        CREATE TRIGGER IF NOT EXISTS search_delete AFTER DELETE ON sessions BEGIN
          DELETE FROM search_postings WHERE session=old.id;
          DELETE FROM search_chars WHERE word NOT IN (SELECT word FROM search_postings);
          DELETE FROM search_words WHERE word NOT IN (SELECT word FROM search_postings);
          DELETE FROM inspection_sessions WHERE id=old.id;
        END;
        CREATE TEMP TABLE IF NOT EXISTS query_words(word TEXT,q INTEGER,kind INTEGER,quality INTEGER,PRIMARY KEY(word,q));
        """)
        if migrate {
            let query = try prepare("SELECT id,title,text FROM sessions")
            defer { sqlite3_finalize(query) }
            while sqlite3_step(query) == SQLITE_ROW {
                let value = SavedSession(id: UUID(uuidString: text(query,0))!, directory: "", title: text(query,1), result: 0,
                                         archived: true, snapshot: Data(), searchableText: text(query,2))
                try indexSearchText(value)
            }
        }
    }
    func indexSearchText(_ value: SavedSession) throws {
        let remove = try prepare("DELETE FROM search_postings WHERE session=?")
        bind(value.id.uuidString,1,remove); defer { sqlite3_finalize(remove) }; try step(remove)
        let word = try prepare("INSERT OR IGNORE INTO search_words VALUES(?)")
        let char = try prepare("INSERT OR IGNORE INTO search_chars VALUES(?,?)")
        let posting = try prepare("INSERT INTO search_postings VALUES(?,?,?,?)")
        defer { sqlite3_finalize(word); sqlite3_finalize(char); sqlite3_finalize(posting) }
        var seen = Set<String>()
        for (field, content) in [value.title, value.searchableText].enumerated() {
            for (position, token) in HistorySearch.tokens(content).enumerated() {
                if seen.insert(token.word).inserted {
                    sqlite3_reset(word); bind(token.word,1,word); try step(word)
                    for c in Set(token.word.map(String.init)) {
                        sqlite3_reset(char); bind(c,1,char); bind(token.word,2,char); try step(char)
                    }
                }
                sqlite3_reset(posting); bind(value.id.uuidString,1,posting); bind(token.word,2,posting)
                sqlite3_bind_int64(posting,3,Int64(position)); sqlite3_bind_int(posting,4,Int32(field)); try step(posting)
            }
        }
        try execute("DELETE FROM search_chars WHERE word NOT IN (SELECT word FROM search_postings); DELETE FROM search_words WHERE word NOT IN (SELECT word FROM search_postings)")
    }
    /// All fuzzy work is over indexed vocabulary, never snapshot files or every transcript.
    public func searchHistory(_ query: String, excluding id: UUID, offset: Int = 0, limit: Int = 40) throws -> HistoryPage {
        let terms = HistorySearch.tokens(query).map(\.word)
        let eligibility = "archived=1 AND eligible=1 AND deleted_at IS NULL AND id<>?1 AND id NOT IN (SELECT id FROM active_sessions) AND (starred=1 OR deadline IS NULL OR deadline>?2)"
        var sql: String
        if terms.isEmpty {
            sql = "SELECT id FROM sessions WHERE \(eligibility) ORDER BY updated DESC,id LIMIT ?3 OFFSET ?4"
        } else {
            try execute("DELETE FROM query_words")
            let insert = try prepare("INSERT OR REPLACE INTO query_words VALUES(?,?,?,?)")
            defer { sqlite3_finalize(insert) }
            for (index, term) in terms.enumerated() {
                let chars = Set(term.map(String.init)).sorted()
                let placeholders = chars.map { _ in "?" }.joined(separator: ",")
                // Every abbreviation character must occur; an edit can remove at most
                // two distinct query characters. Length restricts this typo branch.
                let query = try prepare("SELECT word FROM search_chars WHERE character IN (\(placeholders)) GROUP BY word HAVING COUNT(*)>=? OR (COUNT(*)>=? AND length(word) BETWEEN ? AND ?)")
                defer { sqlite3_finalize(query) }
                for (i,c) in chars.enumerated() { bind(c,Int32(i+1),query) }
                let base = Int32(chars.count+1), allowance = term.count >= 7 ? 2 : (term.count > 2 ? 1 : 0)
                sqlite3_bind_int(query,base,Int32(chars.count))
                sqlite3_bind_int(query,base+1,Int32(max(1,chars.count-allowance)))
                sqlite3_bind_int(query,base+2,Int32(max(1,term.count-allowance)))
                sqlite3_bind_int(query,base+3,Int32(term.count+allowance))
                while true {
                    let status = sqlite3_step(query)
                    if status == SQLITE_DONE { break }
                    guard status == SQLITE_ROW else { throw StoreError(message: "Search index could not be read.") }
                    let word = text(query,0)
                    guard let match = HistorySearch.match(term,word) else { continue }
                    sqlite3_reset(insert); bind(word,1,insert)
                    sqlite3_bind_int(insert,2,Int32(index)); sqlite3_bind_int(insert,3,Int32(match.kind)); sqlite3_bind_int(insert,4,Int32(match.quality)); try step(insert)
                }
            }
            sql = """
            WITH hits AS (
              SELECT p.session,m.q,m.kind,m.quality,p.position,p.field,
                ROW_NUMBER() OVER(PARTITION BY p.session,m.q ORDER BY m.kind,m.quality DESC,p.field,p.position) AS choice
              FROM query_words m JOIN search_postings p ON p.word=m.word
            ), ranked AS (
              SELECT session,MAX(kind) AS worst,SUM(kind) AS kinds,
                SUM(quality)+SUM(CASE WHEN field=0 THEN 5 ELSE 0 END) - MIN(100,MAX(position)-MIN(position))
                  + CASE WHEN COUNT(DISTINCT field)=1 AND MAX(position)-MIN(position)=COUNT(*)-1 AND MIN(position-q)=MAX(position-q) THEN 100 ELSE 0 END AS quality
              FROM hits WHERE choice=1 GROUP BY session HAVING COUNT(*)=\(terms.count)
            )
            SELECT s.id FROM ranked r JOIN sessions s ON s.id=r.session WHERE \(eligibility)
            ORDER BY worst,kinds,quality DESC,updated DESC,s.id LIMIT ?3 OFFSET ?4
            """
        }
        let statement = try prepare(sql); defer { sqlite3_finalize(statement) }
        let batch = max(1,min(100,limit))
        bind(id.uuidString,1,statement); sqlite3_bind_double(statement,2,now().timeIntervalSinceReferenceDate)
        sqlite3_bind_int(statement,3,Int32(batch+1)); sqlite3_bind_int64(statement,4,Int64(max(0,offset)))
        var ids: [UUID] = []
        while true {
            let status = sqlite3_step(statement)
            if status == SQLITE_DONE { break }
            guard status == SQLITE_ROW, let id = UUID(uuidString: text(statement,0)) else { throw StoreError(message: "Search failed.") }
            ids.append(id)
        }
        var results: [HistoryResult] = []
        for id in ids.prefix(batch) {
            guard let metadata = try read(includeSnapshots: false,id:id).first else { continue }
            var snippet: SearchSnippet?
            if !terms.isEmpty {
                let content = try prepare("SELECT text,title FROM sessions WHERE id=?")
                defer { sqlite3_finalize(content) }; bind(id.uuidString,1,content)
                if sqlite3_step(content) == SQLITE_ROW {
                    snippet = HistorySearch.snippet(query: query,text:text(content,0)) ?? HistorySearch.snippet(query:query,text:text(content,1))
                }
            }
            results.append(HistoryResult(session: metadata,snippet:snippet))
        }
        return HistoryPage(results:results,hasMore:ids.count>batch)
    }
    public func historyAvailability(excluding id: UUID) throws -> (Bool,Bool) {
        let statement = try prepare("SELECT COUNT(*),COALESCE(MAX(starred=0),0) FROM sessions WHERE archived=1 AND eligible=1 AND deleted_at IS NULL AND id<>?1 AND id NOT IN (SELECT id FROM active_sessions) AND (starred=1 OR deadline IS NULL OR deadline>?2)")
        defer { sqlite3_finalize(statement) }; bind(id.uuidString,1,statement)
        sqlite3_bind_double(statement,2,now().timeIntervalSinceReferenceDate)
        guard sqlite3_step(statement) == SQLITE_ROW else { throw StoreError(message:"History availability could not be read.") }
        return (sqlite3_column_int(statement,0)>0,sqlite3_column_int(statement,1)>0)
    }
    public func recoveryMetadata(excluding id: UUID) throws -> [SavedSession] {
        let statement = try prepare("SELECT id FROM sessions WHERE deleted_at IS NOT NULL AND id<>? ORDER BY updated DESC,id")
        defer { sqlite3_finalize(statement) }; bind(id.uuidString,1,statement)
        var values: [SavedSession] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            if let target = UUID(uuidString:text(statement,0)), let value = try read(includeSnapshots:false,id:target).first { values.append(value) }
        }
        return values
    }
    /// Inspection has separate, launch-cleared protection and never modifies deadlines.
    public func inspectArchive(id: UUID) throws -> SavedSession {
        try transaction {
        let value = try load(id:id)
        guard value.archived, value.archiveEligible, !value.isRecentlyDeleted,
              value.starred || value.expiry.map({ $0 > now() }) != false else { throw StoreError(message:"The selected archive has expired or is unavailable.") }
        let statement = try prepare("INSERT OR IGNORE INTO inspection_sessions VALUES(?)")
        defer { sqlite3_finalize(statement) }; bind(id.uuidString,1,statement); try step(statement)
        return value
        }
    }
    public func releaseInspection(id: UUID) throws {
        let statement = try prepare("DELETE FROM inspection_sessions WHERE id=?")
        defer { sqlite3_finalize(statement) }; bind(id.uuidString,1,statement); try step(statement)
        _ = try expireArchives()
    }
}
