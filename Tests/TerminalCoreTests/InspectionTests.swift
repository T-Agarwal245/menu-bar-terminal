import XCTest
import TerminalCore

final class InspectionTests: XCTestCase {
    private final class Clock { var now = Date() }
    func testInspectionDoesNotRenewExpiryAndReleaseExpiresImmediately() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let clock = Clock(), store = try TranscriptStore(root:root,now:{ clock.now })
        let value = SavedSession(id:UUID(),directory:"/tmp",title:"metric",result:0,archived:true,snapshot:Data(),searchableText:"training loss")
        try store.save(value)
        let deadline = try store.load(id:value.id).expiry
        _ = try store.inspectArchive(id:value.id)
        XCTAssertEqual(try store.load(id:value.id).expiry,deadline)
        XCTAssertThrowsError(try store.deleteArchive(id:value.id))
        clock.now += TranscriptStore.retention+1
        XCTAssertEqual(try store.expireArchives(),0)
        XCTAssertNoThrow(try store.load(id:value.id))
        XCTAssertTrue(try store.searchHistory("training",excluding:UUID()).results.isEmpty)
        try store.releaseInspection(id:value.id)
        XCTAssertThrowsError(try store.load(id:value.id))
    }
    func testInspectionClearedOnRecoveryAndActivationHandoff() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let clock = Clock(), store = try TranscriptStore(root:root,now:{ clock.now })
        let value = SavedSession(id:UUID(),directory:"/tmp",title:"metric",result:0,archived:true,snapshot:Data(),searchableText:"training loss")
        try store.save(value); _ = try store.inspectArchive(id:value.id)
        _ = try store.protectArchive(id:value.id)
        try store.releaseInspection(id:value.id)
        clock.now += TranscriptStore.retention+1
        XCTAssertEqual(try store.expireArchives(),0)
        try store.releaseArchive(id:value.id)
        XCTAssertEqual(try store.expireArchives(),1)
        try store.save(SavedSession(id:UUID(),directory:"/tmp",title:"second",result:0,archived:true,snapshot:Data(),searchableText:"second"))
        let second = try XCTUnwrap(store.loadAll().first)
        _ = try store.inspectArchive(id:second.id)
        clock.now += TranscriptStore.retention+1
        let restarted = try TranscriptStore(root:root,now:{ clock.now })
        try restarted.recoverInterruptedSessions()
        XCTAssertEqual(try restarted.expireArchives(),1)
        XCTAssertTrue(try restarted.loadAll().isEmpty)
    }
}
