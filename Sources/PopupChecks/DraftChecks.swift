import AppKit
import PopupUI
import TerminalCore

@MainActor final class DraftCheckClock { var now: TimeInterval = 0 }

@MainActor private func approveDraftSwitch(_ controller: AppController) {
    descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.identifier?.rawValue == "confirmation-approve" }!.performClick(nil)
}

@MainActor func checkDrafts(_ controller: AppController, clock: DraftCheckClock) async throws {
    defer { controller.stop() }
    controller.saveErrorHandler = { _ in }
    let terminal = controller.terminal
    controller.showPopup()
    try await awaitCondition("Draft fixture reaches an editable prompt") { terminal.session.promptInputEmpty == true }
    let text = "print 'NATIVE_DRAFT héllo\n世界'"
    terminal.send("\u{1b}[200~" + text + "\u{1b}[201~")
    try await awaitCondition("Multiline draft is known idle") { terminal.session.activity == .idle && terminal.session.promptInputEmpty == false }
    terminal.send("\u{2}\u{2}")
    try await awaitCondition("Cursor movement finishes") { terminal.session.activity == .idle }
    let draft = try await terminal.session.captureDraft()
    let id = terminal.logicalIdentity
    let pid = terminal.session.pid
    controller.closePopup(restoringFocus: false)
    clock.now = 299; terminal.reconcileDraftDeadline()
    check(terminal.session.pid == pid, "Fresh draft keeps the same shell before five minutes")
    clock.now = 300; terminal.reconcileDraftDeadline()
    try await awaitCondition("Five-minute draft retirement completes") { terminal.dismissalPhase == .closed }
    let archive = try await controller.persistence.loadArchive(id)
    check(archive.0.draft == draft && archive.0.result == nil, "Fresh draft-only history retains exact text and cursor without an executed command")
    controller.showPopup()
    try await awaitCondition("Ordinary reopening starts fresh") { terminal.session.promptInputEmpty == true }
    terminal.send("print SWITCH_DRAFT_UNEXECUTED")
    try await awaitCondition("Source draft is editable") { terminal.session.promptInputEmpty == false && terminal.session.activity == .idle }
    let sourceID = terminal.logicalIdentity
    let sourceIdentity = terminal.session.identity
    terminal.keepIdle = true
    controller.activateArchive(id)
    try await awaitCondition("Draft switch explains preservation") { controller.content.isConfirming }
    check(controller.content.confirmationDetail?.contains("cursor will be archived") == true, "Draft warning promises preservation rather than discard")
    controller.content.cancelConfirmation()
    check(terminal.session.identity == sourceIdentity, "Cancel preserves source shell and draft")
    controller.activateArchive(id)
    try await awaitCondition("Draft switch can be approved") { controller.content.isConfirming }
    approveDraftSwitch(controller)
    try await awaitCondition("Target draft restores into a fresh shell") {
        terminal.logicalIdentity == id && !terminal.isReplacing && terminal.session.promptInputEmpty == false && terminal.session.activity == .idle
    }
    let restored = try await terminal.session.captureDraft()
    check(restored == draft && terminal.session.lastCommand == nil, "Restored multiline text and cursor do not execute")
    try await Task.sleep(for: .milliseconds(100))
    check(terminal.displayText.components(separatedBy: "NATIVE_DRAFT").count - 1 == 1, "Saved draft appears exactly once in continuous terminal")
    check(!terminal.keepIdle, "Explicit switching works with Keep idle and replacement resets it")
    let source = try await controller.persistence.loadArchive(sourceID)
    check(source.0.draft?.text == "print SWITCH_DRAFT_UNEXECUTED", "Switch archives a draft-only source")
    terminal.send("\u{3}")
    try await awaitCondition("Restored multiline draft can be cancelled") { terminal.session.promptInputEmpty == true }
    terminal.send("print NATIVE_COMPLETED\n")
    try await awaitCondition("New completed state is saved") { terminal.session.lastCommand?.text == "print NATIVE_COMPLETED" && terminal.session.promptInputEmpty == true }
    try await controller.persistence.flush()
    terminal.send("print NATIVE_PARTIAL_EXCLUDED; sleep 30\n")
    try await awaitCondition("Running switch fixture is active") { terminal.session.currentCommand != nil }
    controller.activateArchive(sourceID)
    try await awaitCondition("Running switch still requires confirmation") { controller.content.isConfirming }
    check(controller.content.confirmationDetail?.contains("last successfully saved") == true, "Running switch describes completed-state preservation")
    approveDraftSwitch(controller)
    try await awaitCondition("Confirmed running switch opens saved draft") { terminal.logicalIdentity == sourceID && !terminal.isReplacing && terminal.session.promptInputEmpty == false }
    let saved = try await controller.persistence.loadArchive(id)
    check(saved.1.retainedText.contains("NATIVE_COMPLETED") && !saved.1.retainedText.contains("NATIVE_PARTIAL_EXCLUDED"), "Running switch retains completed output and excludes partial work")

    terminal.send("\u{3}")
    try await awaitCondition("Reported-example source has an empty prompt") { terminal.session.promptInputEmpty == true }
    terminal.send("ls\n")
    try await awaitCondition("Reported-example ls completes") { terminal.session.lastCommand?.text == "ls" && terminal.session.promptInputEmpty == true }
    try await controller.persistence.flush()
    terminal.send("slee")
    try await awaitCondition("Reported-example slee remains unsubmitted") { terminal.session.promptInputEmpty == false && terminal.session.activity == .idle }
    let typed = try await terminal.session.captureDraft()
    let reportedID = terminal.logicalIdentity
    controller.activateArchive(id)
    try await awaitCondition("Reported-example history switch requires confirmation") { controller.content.isConfirming }
    approveDraftSwitch(controller)
    try await awaitCondition("Reported-example switches away") { terminal.logicalIdentity == id && !terminal.isReplacing && terminal.session.promptInputEmpty == true }
    let reportedArchive = try await controller.persistence.loadArchive(reportedID)
    check(reportedArchive.0.title == "ls" && reportedArchive.0.draft == typed, "ls output and unsubmitted slee/cursor are saved together")
    controller.activateArchive(reportedID)
    try await awaitCondition("Reported-example source reopens") { terminal.logicalIdentity == reportedID && !terminal.isReplacing && terminal.session.promptInputEmpty == false }
    let reportedRestored = try await terminal.session.captureDraft()
    check(reportedRestored == EditableDraft(text: "slee", cursor: 4) && terminal.session.lastCommand == nil,
          "Reopening ls history restores slee at cursor four without executing it")
}
