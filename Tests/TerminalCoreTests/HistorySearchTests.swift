import XCTest
import TerminalCore
import CSQLite
@testable import TerminalCore

final class HistorySearchTests: XCTestCase {
    private func store() throws -> (TranscriptStore, URL) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return (try TranscriptStore(root:root),root)
    }
    private func save(_ store: TranscriptStore, _ text: String, title: String = "python train.py", id: UUID = UUID(), updated: Date = Date()) throws -> UUID {
        var value = SavedSession(id:id,directory:"/tmp",title:title,result:0,archived:true,snapshot:Data("fixture".utf8),searchableText:text)
        value.updated = updated; try store.save(value); return id
    }
    func testFuzzyRetrievalRankingAndOriginalHighlights() throws {
        let (store,root) = try store(); defer { try? FileManager.default.removeItem(at:root) }
        let exact = try save(store,"Training loss 0.03\n--dry-run foo_bar src/main.swift")
        _ = try save(store,"train loss",title:"unrelated")
        for query in ["training loss","train los","trn los","traning loss","TRAINING LOSS","--dry-run","foo_bar","src/main.swift"] {
            let page = try store.searchHistory(query,excluding:UUID())
            XCTAssertTrue(page.results.contains { $0.session.id == exact },query)
        }
        let snippet = try XCTUnwrap(store.searchHistory("trn los",excluding:UUID()).results.first { $0.session.id == exact }?.snippet)
        XCTAssertTrue(snippet.text.contains("Training loss"))
        let ns = snippet.text as NSString
        XCTAssertTrue(snippet.highlights.contains { ns.substring(with:$0) == "T" })
        XCTAssertFalse(snippet.highlights.contains { ns.substring(with:$0) == "a" })
        XCTAssertTrue(try store.searchHistory("training absent",excluding:UUID()).results.isEmpty)
        XCTAssertNil(HistorySearch.match("tr", "turbine"))
        XCTAssertNil(HistorySearch.match("trn", "t____________r____________n"))
    }
    func testExactOutputBeatsWeakCommandAndTieUsesRecency() throws {
        let (store,root) = try store(); defer { try? FileManager.default.removeItem(at:root) }
        let old = try save(store,"training loss",title:"python",updated:Date()-100)
        let new = try save(store,"training loss",title:"python",updated:Date())
        let weak = try save(store,"unrelated",title:"traning loss")
        let ids = try store.searchHistory("training loss",excluding:UUID()).results.map(\.session.id)
        XCTAssertEqual(ids,[new,old,weak])
        let nearby = try save(store,"training loss",title:"other")
        let far = try save(store,"training a b c d e loss",title:"other")
        let ordered = try store.searchHistory("training loss",excluding:UUID()).results.map(\.session.id)
        XCTAssertLessThan(try XCTUnwrap(ordered.firstIndex(of:nearby)),try XCTUnwrap(ordered.firstIndex(of:far)))
    }
    func testReplacementRollbackEligibilityAndBatches() throws {
        let (store,root) = try store(); defer { try? FileManager.default.removeItem(at:root) }
        let id = try save(store,"obsolete metric")
        store.failAt = .beforeCommit
        XCTAssertThrowsError(try save(store,"new metric",id:id)); store.failAt = nil
        XCTAssertEqual(try store.searchHistory("obsolete",excluding:UUID()).results.count,1)
        _ = try save(store,"replacement metric",id:id)
        XCTAssertTrue(try store.searchHistory("obsolete",excluding:UUID()).results.isEmpty)
        try store.deleteArchive(id:id)
        XCTAssertTrue(try store.searchHistory("replacement",excluding:UUID()).results.isEmpty)
        try store.restoreArchive(id:id)
        XCTAssertEqual(try store.searchHistory("replacement",excluding:UUID()).results.count,1)
        XCTAssertTrue(try store.searchHistory("replacement",excluding:id).results.isEmpty)
        _ = try store.protectArchive(id:id)
        XCTAssertTrue(try store.searchHistory("replacement",excluding:UUID()).results.isEmpty)
        try store.releaseArchive(id:id)
        for i in 0..<12 { _ = try save(store,"metric \(i)") }
        let page = try store.searchHistory("metric",excluding:UUID(),limit:5)
        XCTAssertEqual(page.results.count,5); XCTAssertTrue(page.hasMore)
        let next = try store.searchHistory("metric",excluding:UUID(),offset:5,limit:5)
        XCTAssertTrue(Set(page.results.map(\.session.id)).isDisjoint(with: next.results.map(\.session.id)))
        // Candidate/snippet search must not touch snapshot files.
        for file in try FileManager.default.contentsOfDirectory(at:root,includingPropertiesForKeys:nil) where file.pathExtension == "snapshot" { try FileManager.default.removeItem(at:file) }
        XCTAssertEqual(try store.searchHistory("metric",excluding:UUID(),limit:5).results.count,5)
    }
    func testVersionFiveMigrationBuildsIndexWithoutChangingArchives() throws {
        let (store,root) = try store(); defer { try? FileManager.default.removeItem(at:root) }
        let id = try save(store,"Training loss 0.01")
        let before = try store.load(id:id)
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(root.appendingPathComponent("sessions.sqlite").path,&db),SQLITE_OK)
        defer { sqlite3_close(db) }
        XCTAssertEqual(sqlite3_exec(db,"DROP TRIGGER search_delete; DROP TABLE search_postings; DROP TABLE search_chars; DROP TABLE search_words; PRAGMA user_version=5;",nil,nil,nil),SQLITE_OK)
        let migrated = try TranscriptStore(root:root)
        XCTAssertEqual(try migrated.load(id:id),before)
        XCTAssertEqual(try migrated.searchHistory("trn los",excluding:UUID()).results.map(\.session.id),[id])
        XCTAssertEqual(try migrated.searchHistory("traning loss",excluding:UUID()).results.map(\.session.id),[id])
    }
    func testRepresentativeVocabularyEvaluation() throws {
        let (store,root) = try store(); defer { try? FileManager.default.removeItem(at:root) }
        for i in 0..<120 {
            _ = try save(store,(0..<80).map { "epoch \($0) step \(i*80+$0) training loss 0.023 accuracy 0.98 src/main.swift --dry-run" }.joined(separator:"\n"))
        }
        let begin = Date()
        for query in ["trn los","traning loss","training loss","--dry-run","src/main.swift"] {
            let page = try store.searchHistory(query,excluding:UUID(),limit:20)
            XCTAssertEqual(page.results.count,20); XCTAssertTrue(page.hasMore)
        }
        let size = try FileManager.default.attributesOfItem(atPath:root.appendingPathComponent("sessions.sqlite").path)[.size]!
        print("SEARCH_EVALUATION archives=120 rows_each=80 queries=5 total_ms=\(Date().timeIntervalSince(begin)*1000) sqlite_bytes=\(size)")
    }
}
