import XCTest
import AppKit
import PopupUI
import TerminalCore

@MainActor final class RecoveryHistoryUITests: XCTestCase {
    private func buttons(_ view: NSView) -> [NSButton] {
        (view as? NSButton).map { [$0] } ?? view.subviews.flatMap { buttons($0) }
    }
    private func button(_ content: PopupViewController, _ id: String) -> NSButton? {
        buttons(content.view).first { $0.identifier?.rawValue == id }
    }
    private func value(_ title: String, recovery: Bool = false) -> SavedSession {
        var value = SavedSession(id: UUID(), directory: "/tmp", title: title, result: 0,
                                 archived: true, snapshot: Data(), searchableText: "")
        if recovery { value.deletedAt = Date(); value.deleteAfter = Date() + 1800 }
        return value
    }
    func testCollapsedRecoveryCountRestorePurgeAndHiddenAtZero() throws {
        _ = NSApplication.shared
        let content = PopupViewController(), ordinary = value("ordinary"), deleted = value("deleted", recovery: true)
        var restored: UUID?, purged: UUID?, purgedAll = false
        content.onRestoreArchive = { restored = $0 }; content.onPurgeArchive = { purged = $0 }
        content.onPurgeRecentlyDeleted = { purgedAll = true }
        content.updateHistory([ordinary], recentlyDeleted: [deleted])
        XCTAssertTrue(try XCTUnwrap(button(content, "recovery-disclosure")).title.contains("(1)"))
        XCTAssertNil(button(content, "recovery-restore-\(deleted.id)"))
        try XCTUnwrap(button(content, "recovery-delete-all")).performClick(nil)
        XCTAssertTrue(purgedAll)
        try XCTUnwrap(button(content, "recovery-disclosure")).performClick(nil)
        try XCTUnwrap(button(content, "recovery-restore-\(deleted.id)")).performClick(nil)
        try XCTUnwrap(button(content, "recovery-purge-\(deleted.id)")).performClick(nil)
        XCTAssertEqual(restored, deleted.id); XCTAssertEqual(purged, deleted.id)
        XCTAssertFalse(buttons(content.view).contains { $0.accessibilityLabel() == "Star deleted" })
        content.updateHistory([ordinary])
        XCTAssertNil(button(content, "recovery-disclosure"))
        XCTAssertNil(button(content, "recovery-delete-all"))
    }
    func testBulkChoiceResetsAndClearlyLabelsBothOutcomes() throws {
        _ = NSApplication.shared
        let content = PopupViewController()
        var choices: [Bool] = []
        content.onDeleteAllArchives = { choices.append($0) }
        content.updateHistory([value("ordinary")])
        try XCTUnwrap(button(content, "archive-delete-all")).performClick(nil)
        XCTAssertFalse(content.bulkRecoveryEnabled)
        XCTAssertEqual(button(content, "bulk-deletion-confirm")?.title, "Delete permanently")
        try XCTUnwrap(button(content, "bulk-recovery-option")).performClick(nil)
        XCTAssertTrue(content.bulkRecoveryEnabled)
        XCTAssertEqual(button(content, "bulk-deletion-confirm")?.title, "Move to Recently deleted")
        try XCTUnwrap(button(content, "bulk-deletion-confirm")).performClick(nil)
        XCTAssertEqual(choices, [true])
        try XCTUnwrap(button(content, "archive-delete-all")).performClick(nil)
        XCTAssertFalse(content.bulkRecoveryEnabled)
        try XCTUnwrap(button(content, "bulk-deletion-confirm")).performClick(nil)
        XCTAssertEqual(choices, [true, false])
        try XCTUnwrap(button(content, "archive-delete-all")).performClick(nil)
        try XCTUnwrap(button(content, "bulk-deletion-cancel")).performClick(nil)
        XCTAssertFalse(content.isBulkDeletionPresented)
        XCTAssertEqual(choices, [true, false])
    }
}
