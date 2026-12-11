import XCTest
import AppKit
import PopupUI
import TerminalCore

@MainActor final class SearchDetailsUITests: XCTestCase {
    private func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
    func testDetailsAndSnippetsDoNotStartShellOrResetQuery() throws {
        _ = NSApplication.shared
        let ui = PopupViewController(), adapter = TerminalAdapter()
        ui.terminal = adapter
        defer { adapter.stop() }
        let foreground = RenderedSnapshot.RGB(red:65535,green:0,blue:0), background = RenderedSnapshot.RGB(red:0,green:0,blue:0)
        let snapshot = RenderedSnapshot(rows:[.init(runs:[.init(text:"Training loss 0.05",foreground:foreground,background:background)])])
        var value = SavedSession(id:UUID(),directory:"/tmp",title:"python train.py",result:0,archived:true,snapshot:try snapshot.encoded(),searchableText:snapshot.retainedText)
        value.expiry = Date()+60
        ui.showHistory(); ui.setSearchQuery("trn los")
        let storeRoot = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:storeRoot) }
        let store = try TranscriptStore(root:storeRoot)
        try store.save(value)
        ui.updateSearchPage(try store.searchHistory("trn los",excluding:UUID()),append:false)
        let snippet = try XCTUnwrap(descendants(ui.view).compactMap { $0 as? NSTextField }.first { $0.identifier?.rawValue.hasPrefix("search-snippet-") == true })
        XCTAssertTrue(snippet.stringValue.contains("Training loss"))
        var left = 0; ui.onLeaveDetails = { left += 1 }
        ui.showDetails(value,snapshot:snapshot)
        XCTAssertTrue(ui.isShowingDetails); XCTAssertEqual(adapter.session.pid,0)
        let text = try XCTUnwrap(descendants(ui.view).compactMap { $0 as? NSTextView }.first { $0.accessibilityLabel() == "Retained archive output" })
        XCTAssertEqual(text.string,snapshot.retainedText)
        XCTAssertFalse(text.isEditable); XCTAssertTrue(text.isSelectable)
        let color = text.textStorage?.attribute(.foregroundColor,at:0,effectiveRange:nil) as? NSColor
        XCTAssertGreaterThan(color?.redComponent ?? 0,0.9)
        ui.leaveDetails()
        XCTAssertEqual(left,1); XCTAssertEqual(ui.historyQuery,"trn los"); XCTAssertEqual(ui.historyItems.map(\.id),[value.id])
        XCTAssertEqual(adapter.session.pid,0)
        ui.showDetails(value,snapshot:snapshot); ui.cancelHistoryActions()
        XCTAssertFalse(ui.isShowingDetails); XCTAssertEqual(left,2)
    }
}

@MainActor final class OutputExportTests: XCTestCase {
    func testImmutablePlainTextFileExport() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:url) }
        let text = "first line\nUnicode 界 café\nlast line"
        try await OutputExport.write(text,to:url)
        XCTAssertEqual(try String(contentsOf:url,encoding:.utf8),text)
    }
}

@MainActor final class InspectionFilteringTests: XCTestCase {
    private final class Clock: @unchecked Sendable {
        let lock = NSLock()
        private var date = Date()
        func now() -> Date { lock.lock(); defer { lock.unlock() }; return date }
        func advance() { lock.lock(); defer { lock.unlock() }; date += TranscriptStore.retention+1 }
    }
    func testExpiredInspectionIsExcludedFromEveryHistoryAccessPath() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let clock = Clock(), persistence = SessionPersistence(root:root,now:{ clock.now() })
        let value = SavedSession(id:UUID(),directory:"/tmp",title:"training loss",result:0,archived:true,snapshot:Data(),searchableText:"")
        persistence.checkpointSaved(value,snapshot:RenderedSnapshot(rows:[]),archived:true)
        try await persistence.flush()
        _ = try await persistence.inspectArchive(value.id)
        clock.advance()
        let history = try await persistence.historyContents(excluding:UUID())
        let search = try await persistence.searchHistory("training",excluding:UUID())
        XCTAssertTrue(history.archives.isEmpty); XCTAssertTrue(search.results.isEmpty)
        do { _ = try await persistence.loadArchive(value.id); XCTFail("Expired inspection cannot be reopened") }
        catch { }
        let retained = await persistence.stableSave(value.id)
        XCTAssertNotNil(retained,"Details remains inspectable until its protection is released")
        await persistence.endInspection(value.id)
        let removed = await persistence.stableSave(value.id)
        XCTAssertNil(removed)
    }
}
