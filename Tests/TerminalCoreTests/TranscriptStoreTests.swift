import XCTest
import Foundation
import TerminalCore
import PopupUI

final class TranscriptStoreTests: XCTestCase {
    private func root() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("transcript-store-\(UUID())") }
    private func value(id: UUID = UUID(), text: String = "old") throws -> SavedSession {
        let color = RenderedSnapshot.RGB(red: 12345, green: 45678, blue: 99)
        let snapshot = RenderedSnapshot(rows: [RenderedSnapshot.Row(runs: [.init(text: text, foreground: color, background: color)], usedColumns: 3)])
        return SavedSession(id: id, directory: "/tmp", title: "print \(text)", result: 7, archived: false,
                            snapshot: try snapshot.encoded(), searchableText: snapshot.retainedText)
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
