import AppKit
import PopupUI
import TerminalCore

@MainActor func checkRetention(_ controller: AppController) async throws {
    defer { controller.stop() }
    controller.saveErrorHandler = { _ in }
    controller.showPopup()
    let terminal = controller.terminal, persistence = controller.persistence
    try await awaitCondition("Retention fixture reaches prompt") { terminal.session.promptInputEmpty == true }
    let size = controller.popover.contentSize
    terminal.send("print STARRED_HISTORY_OUTPUT\n")
    try await awaitCondition("Retention fixture saves completed work") {
        terminal.session.lastCommand?.text == "print STARRED_HISTORY_OUTPUT" && terminal.session.promptInputEmpty == true
    }
    try await persistence.flush()
    let id = terminal.logicalIdentity
    let star = descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.accessibilityLabel() == "Star current session" }!
    star.performClick(nil)
    try await awaitCondition("Terminal Star persists") { terminal.starred && !terminal.isChangingStar }
    let overflow = descendants(controller.content.view).compactMap { $0 as? NSPopUpButton }.first!
    let discard = overflow.menu!.items.first { $0.title == "Close without saving" }!
    check(!discard.isEnabled, "Star disables destructive overflow action")
    terminal.keepIdle = true
    terminal.send("exit\n")
    try await awaitCondition("Starred explicit exit starts default replacement") {
        terminal.logicalIdentity != id && !terminal.isReplacing && terminal.session.promptInputEmpty == true
    }
    check(!terminal.starred && !terminal.keepIdle, "Exit resets replacement flags")
    controller.content.showHistory(); controller.refreshHistory()
    try await awaitCondition("History exposes starred item") { controller.content.historyItems.first?.id == id }
    check(controller.content.historyItems.first?.starred == true, "Archive retains Star after explicit exit")
    let updated = controller.content.historyItems.first!.updated
    let rowStar = descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.accessibilityLabel() == "Star print STARRED_HISTORY_OUTPUT" }!
    let delete = descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.title == "Delete permanently" }!
    check(!delete.isEnabled, "Starred History delete is disabled")
    rowStar.performClick(nil)
    try await awaitCondition("History unstar persists without reordering") { controller.content.historyItems.first?.starred == false }
    let unstarred = try await persistence.loadArchive(id)
    check(unstarred.0.expiry != nil && unstarred.0.updated == updated, "Unstar adds expiry without moving archive")
    let starAgain = descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.accessibilityLabel() == "Star print STARRED_HISTORY_OUTPUT" }!
    starAgain.performClick(nil)
    try await awaitCondition("History can star an item") { controller.content.historyItems.first?.starred == true }
    controller.activateArchive(id)
    try await awaitCondition("History Star carries into reopened session") {
        terminal.logicalIdentity == id && terminal.starred && !terminal.isReplacing && terminal.session.promptInputEmpty == true
    }
    try await terminal.setStar(false)
    terminal.send("print UNSAVED_PARTIAL; sleep 30\n")
    try await awaitCondition("Discard fixture is running") { terminal.session.currentCommand != nil }
    let previousPID = terminal.session.pid
    controller.content.menuWillOpen(overflow.menu!)
    check(controller.content.isTrackingSessionMenu, "Overflow menu tracks separately from popup dismissal")
    overflow.menu!.performActionForItem(at: overflow.menu!.items.firstIndex(of: discard)!)
    controller.content.menuDidClose(overflow.menu!)
    try await awaitCondition("Discard terminates work and starts fresh in popup") {
        terminal.session.pid != previousPID && terminal.session.promptInputEmpty == true
    }
    let history = try await persistence.history(excluding: terminal.logicalIdentity)
    check(!history.contains { $0.id == id }, "Discard removes original and extended logical content")
    check(controller.popover.isShown && controller.popover.contentSize == size, "Retention controls preserve popup visibility and dimensions")
}
