import AppKit
import PopupUI
import TerminalCore

@MainActor func checkHistory(_ controller: AppController) async throws {
    let terminal = controller.terminal
    let persistence = controller.persistence
    controller.saveErrorHandler = { _ in }
    controller.showPopup()
    try await awaitCondition("History fixture reaches idle") { terminal.session.activity == .idle }
    let popupSize = controller.popover.contentSize
    controller.content.showHistory()
    controller.refreshHistory()
    try await Task.sleep(for: .milliseconds(100))
    check(controller.content.historyItems.isEmpty, "Empty history contains no live sessions")
    let reopen = descendants(controller.content.view).compactMap { $0 as? NSButton }.first { $0.title == "Reopen last" }!
    check(!reopen.isEnabled, "Reopen last is disabled for empty history")
    controller.content.showTerminal()
    let firstID = terminal.logicalIdentity
    terminal.send("cd /tmp; print '\\e[31mHISTORY_RED\\e[0m'\n")
    try await awaitCondition("First history completion saves") { persistence.successfulWrites > 0 }
    try await persistence.flush()
    controller.archiveSession()
    try await awaitCondition("Manual archive ends old shell and starts fresh") {
        terminal.logicalIdentity != firstID && terminal.session.activity == .idle && !terminal.isReplacing
    }
    let first = try await persistence.savedSessions().first { $0.id == firstID }!
    check(first.archived && first.searchableText.contains("HISTORY_RED"), "Manual archive persists completed colored output")
    let secondID = terminal.logicalIdentity
    terminal.send("print SECOND_ARCHIVE\n")
    try await awaitCondition("Second command completes") { terminal.session.activity == .idle && terminal.session.lastCommand != nil }
    try await persistence.flush()
    controller.archiveSession()
    try await awaitCondition("Second archive commits") { terminal.logicalIdentity != secondID && !terminal.isReplacing && terminal.session.activity == .idle }
    let pid = terminal.session.pid
    let identity = terminal.session.identity
    terminal.send("draft never executed")
    controller.archiveSession()
    check(terminal.session.pid == pid && terminal.session.identity == identity, "Manual archive retains unsubmitted drafts")
    controller.content.showHistory(); controller.refreshHistory()
    try await awaitCondition("History shows newest first") { controller.content.historyItems.first?.id == secondID }
    try captureHistory(controller, name: "list")
    check(controller.popover.contentSize == popupSize && terminal.session.pid == pid, "Browsing preserves popup dimensions and live shell")
    controller.activateArchive(firstID)
    try await awaitCondition("Draft requires confirmation") { controller.content.isConfirming }
    controller.content.cancelConfirmation()
    check(!controller.content.isShowingHistory && terminal.session.identity == identity && terminal.displayText.contains("draft never executed"), "Cancel returns to intact draft and shell")
    terminal.send("\u{15}")
    terminal.send("\n")
    try await awaitCondition("Cleared draft returns to idle") { terminal.session.activity == .idle }
    controller.activateArchive(firstID)
    try await awaitCondition("Archive opens in a fresh shell") { terminal.logicalIdentity == firstID && terminal.session.activity == .idle && !terminal.isReplacing }
    check(terminal.session.pid != pid && terminal.displayText.contains("HISTORY_RED"), "Reopen restores output after retiring original shell")
    check(URL(fileURLWithPath: terminal.session.currentDirectory).resolvingSymlinksInPath().path == URL(fileURLWithPath: first.directory).resolvingSymlinksInPath().path, "Reopen starts in saved directory")
    check(terminal.session.lastCommand == nil, "Reopen executes no historical command")
    try await Task.sleep(for: .milliseconds(250))
    try captureHistory(controller, name: "terminal")
    controller.archiveSession()
    try await awaitCondition("Unused reopened session rearchives") { terminal.logicalIdentity != firstID && !terminal.isReplacing && terminal.session.activity == .idle }
    let rearchived = try await persistence.savedSessions().first { $0.id == firstID }!
    let rearchivedSnapshot = try RenderedSnapshot.decode(rearchived.snapshot)
    let originalSnapshot = try RenderedSnapshot.decode(first.snapshot)
    check(rearchived.title == first.title && rearchivedSnapshot == originalSnapshot && rearchived.updated > first.updated,
          "Rearchive without commands preserves exact title/output and updates time")
    let reordered = try await persistence.history(excluding: terminal.logicalIdentity)
    check(reordered.first?.id == firstID, "Rearchived item moves to top")

    terminal.send("print SAFE_COMPLETED\n")
    try await awaitCondition("Source completion captured") { terminal.session.activity == .idle && terminal.session.lastCommand?.text == "print SAFE_COMPLETED" }
    try await persistence.flush()
    let sourceID = terminal.logicalIdentity
    terminal.send("print PARTIAL_DISCARDED; sleep 30\n")
    try await awaitCondition("Source is running") { terminal.session.currentCommand != nil }
    let sourcePID = terminal.session.pid
    controller.activateArchive(UUID())
    try await awaitCondition("Missing archive reports error") { controller.content.visibleError?.contains("Could not open saved session") == true }
    check(terminal.session.pid == sourcePID && !controller.content.isConfirming, "Target load failure leaves running work untouched")
    controller.content.onReopenLast?()
    try await awaitCondition("Running source requires warning") { controller.content.isConfirming }
    try captureHistory(controller, name: "confirmation")
    check(controller.content.confirmationDetail?.contains("last successfully saved") == true, "Warning explains completed-state preservation")
    controller.content.cancelConfirmation()
    check(terminal.session.pid == sourcePID && terminal.session.currentCommand != nil, "Cancel retains running source")
    await persistence.injectFailure(.beforeFile)
    controller.activateArchive(firstID)
    try await awaitCondition("Save-failure fixture confirmation") { controller.content.isConfirming }
    approveHistory(controller)
    try await awaitCondition("Source archive failure reports error") { !terminal.isReplacing && controller.content.visibleError?.contains("Could not switch") == true }
    check(terminal.session.pid == sourcePID, "Source save failure retains live shell")
    await persistence.injectFailure(nil)
    controller.activateArchive(firstID)
    try await awaitCondition("Retry switch confirmation") { controller.content.isConfirming }
    approveHistory(controller)
    try await awaitCondition("Confirmed running switch completes") { terminal.logicalIdentity == firstID && !terminal.isReplacing && terminal.session.activity == .idle }
    let source = try await persistence.savedSessions().first { $0.id == sourceID }!
    check(source.archived && source.title == "print SAFE_COMPLETED" && !source.searchableText.contains("PARTIAL_DISCARDED"),
          "Active switch archives only completed state, excluding partial output and command metadata")

    // Extend an existing identity and cap the combined old/new display.
    terminal.send("for i in {1..2300}; do print COMBINED_$i; done\n")
    try await awaitCondition("Reopened command completes") { terminal.session.activity == .idle && terminal.session.lastCommand != nil }
    try await persistence.flush()
    controller.archiveSession()
    try await awaitCondition("Combined output archived") { terminal.logicalIdentity != firstID && !terminal.isReplacing && terminal.session.activity == .idle }
    let values = try await persistence.savedSessions()
    let combined = values.first { $0.id == firstID }!
    check(values.filter { $0.id == firstID }.count == 1 && combined.title.contains("COMBINED"), "Reopening replaces one logical entry with executed title")
    let combinedSnapshot = try RenderedSnapshot.decode(combined.snapshot)
    check(combinedSnapshot.rows.count == 2000 && combined.searchableText.contains("COMBINED_2300") && !combined.searchableText.contains("HISTORY_RED"), "Combined output retains newest 2000 rows")

    // First-command replacement must create no archive for the interrupted source.
    let beforeBlank = try await persistence.savedSessions()
    terminal.saveOnHide()
    try await Task.sleep(for: .milliseconds(100))
    let afterBlankHide = try await persistence.savedSessions()
    check(afterBlankHide == beforeBlank, "Blank idle hide creates no checkpoint")
    try await awaitCondition("Blank dismissal retires shell") { terminal.dismissalPhase == .closed }
    terminal.openTerminal()
    try await awaitCondition("Reopening blank terminal starts fresh") { terminal.session.promptInputEmpty == true }
    let blankID = terminal.logicalIdentity
    terminal.send("print FIRST_PARTIAL; sleep 30\n")
    try await awaitCondition("First command running") { terminal.session.currentCommand != nil }
    controller.activateArchive(firstID)
    try await awaitCondition("First command warning displayed") { controller.content.isConfirming }
    check(controller.content.confirmationDetail?.contains("Nothing from this session will be archived") == true, "First-command warning accurately says no archive")
    controller.content.cancelConfirmation()
    check(terminal.logicalIdentity == blankID && terminal.session.currentCommand != nil, "First-command cancellation preserves work")
    controller.activateArchive(firstID)
    try await awaitCondition("First command warning repeated") { controller.content.isConfirming }
    approveHistory(controller)
    try await awaitCondition("First command switch completes") { terminal.logicalIdentity == firstID && terminal.session.activity == .idle && !terminal.isReplacing }
    let afterFirst = try await persistence.savedSessions()
    check(afterFirst == beforeBlank && afterFirst.allSatisfy { $0.id != blankID },
          "Interrupted first command leaves all durable records unchanged")

    // A launch failure retains historical content and retry installs it only once.
    controller.archiveSession()
    try await awaitCondition("Prepare launch failure source") { terminal.logicalIdentity != firstID && terminal.session.activity == .idle && !terminal.isReplacing }
    terminal.send("print BEFORE_LAUNCH_FAILURE\n")
    try await awaitCondition("Launch failure source completes") { terminal.session.activity == .idle && terminal.session.lastCommand != nil }
    let launchSourceID = terminal.logicalIdentity
    terminal.launchSession = { throw POSIXError(.EIO) }
    controller.activateArchive(firstID)
    try await awaitCondition("Fresh-shell failure is visible") { terminal.lastError != nil && !terminal.isReplacing }
    let failedDisplay = terminal.displayText
    check(failedDisplay.contains("COMBINED_2300") && terminal.session.pid == 0, "Failed launch preserves displayed history")
    let afterFailure = try await persistence.savedSessions()
    check(afterFailure.contains { $0.id == firstID && $0.archived }, "Failed launch preserves durable selected archive")
    check(afterFailure.contains { $0.id == launchSourceID && $0.archived && $0.searchableText.contains("BEFORE_LAUNCH_FAILURE") },
          "Failed launch preserves committed source archive")
    terminal.launchSession = nil
    terminal.start()
    try await awaitCondition("Retry launches fresh shell") { terminal.session.activity == .idle }
    check(terminal.displayText.components(separatedBy: "COMBINED_2300").count == failedDisplay.components(separatedBy: "COMBINED_2300").count,
          "Retry does not append duplicate historical content")
    // A missing saved directory falls back without losing its transcript.
    try await persistence.flush()
    let store = try TranscriptStore(root: persistence.root)
    let fallbackID = UUID()
    let longTitle = String(repeating: "long command ", count: 30)
    let fallback = SavedSession(id: fallbackID, directory: "/missing-history-\(UUID())", title: longTitle,
        result: 0, archived: true, snapshot: combined.snapshot, searchableText: combined.searchableText)
    try store.save(fallback)
    controller.activateArchive(fallbackID)
    try await awaitCondition("Missing directory opens in home") { terminal.logicalIdentity == fallbackID && terminal.session.activity == .idle && !terminal.isReplacing }
    check(terminal.session.currentDirectory == NSHomeDirectory() && terminal.lastNotice?.contains("home directory") == true,
          "Missing directory fallback explains home and retains saved output")
    controller.content.showHistory(); controller.refreshHistory()
    try await awaitCondition("Fallback source is excluded from history") { !controller.content.historyItems.contains { $0.id == fallbackID } }
    controller.content.showTerminal()
    controller.archiveSession()
    try await awaitCondition("Fallback rearchive finishes") { terminal.logicalIdentity != fallbackID && !terminal.isReplacing && terminal.session.activity == .idle }
    controller.refreshHistory()
    try await awaitCondition("Long title is available") { controller.content.historyItems.first?.id == fallbackID }
    let longButton = descendants(controller.content.view).compactMap { $0 as? NSButton }.first { $0.title == longTitle }
    check(longButton?.toolTip == longTitle && longButton?.lineBreakMode == .byTruncatingTail, "Long command titles truncate and expose full hover text")

    controller.content.showHistory()
    try await Task.sleep(for: .milliseconds(200))
    check(controller.popover.contentSize == popupSize, "Long history titles never enlarge the popup")
    controller.content.showTerminal()

    let beforeEmpty = try await persistence.savedSessions()
    var empty = fallback
    empty.id = UUID(); empty.title = ""; empty.result = nil; empty.archiveEligible = false
    try store.save(empty)
    controller.refreshHistory()
    try await Task.sleep(for: .milliseconds(100))
    let afterEmpty = try await persistence.savedSessions()
    check(afterEmpty == beforeEmpty && !controller.content.historyItems.contains { $0.id == empty.id },
          "Ineligible empty sessions never appear in History")

    // Corrupt and unsupported targets must also leave drafts and running work alone.
    for bytes in [Data("broken snapshot".utf8), Data(String(decoding: combined.snapshot, as: UTF8.self).replacingOccurrences(of: "\"version\":1", with: "\"version\":99").utf8)] {
        var invalid = fallback
        invalid.id = UUID(); invalid.snapshot = bytes; invalid.updated = Date()
        try store.save(invalid)
        terminal.send("unsubmitted draft")
        let before = terminal.session.identity
        let writes = persistence.successfulWrites
        controller.content.showSessionError(nil)
        controller.content.onReopenLast?()
        try await awaitCondition("Invalid newest target reports load error") { controller.content.visibleError?.contains("Could not open saved session") == true }
        check(terminal.session.identity == before && terminal.displayText.contains("unsubmitted draft") && persistence.successfulWrites == writes,
              "Reopen last validates corrupt/unsupported targets before changing source or draft")
        terminal.send("\u{15}\n")
        try await awaitCondition("Invalid-target fixture clears draft") { terminal.session.activity == .idle }
    }
    terminal.send("recheck draft")
    controller.activateArchive(firstID)
    try await awaitCondition("Activity recheck fixture confirms") { controller.content.isConfirming }
    let changedSource = terminal.logicalIdentity
    terminal.send("\u{15}print RECHECK_COMPLETE\n")
    try await awaitCondition("Source activity changes before approval") { terminal.session.activity == .idle && terminal.session.lastCommand?.text == "print RECHECK_COMPLETE" }
    approveHistory(controller)
    try await awaitCondition("Changed activity switches using current completed state") { terminal.logicalIdentity == firstID && terminal.session.activity == .idle && !terminal.isReplacing }
    let changed = try await persistence.savedSessions().first { $0.id == changedSource }!
    check(changed.title == "print RECHECK_COMPLETE", "Approval rechecks activity and resolves pending completed saves")
    terminal.send("identity draft")
    controller.activateArchive(secondID)
    try await awaitCondition("Identity recheck fixture confirms") { controller.content.isConfirming }
    let previousIdentity = terminal.session.identity
    terminal.send("\u{15}exit\n")
    try await awaitCondition("Shell exits while confirmation is open") { terminal.session.identity != previousIdentity && terminal.session.activity == .idle && !terminal.isReplacing }
    let newIdentity = terminal.session.identity
    approveHistory(controller)
    try await Task.sleep(for: .milliseconds(100))
    check(terminal.session.identity == newIdentity && terminal.logicalIdentity != secondID,
          "Stale confirmation cannot replace a different shell identity")
    controller.stop()
    print("PASS: History navigation, lifecycle, replacement, and startup retry checks complete")
}

@MainActor private func approveHistory(_ controller: AppController) {
    descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.identifier?.rawValue == "confirmation-approve" }!.performClick(nil)
}

@MainActor private func captureHistory(_ controller: AppController, name: String) throws {
    guard CommandLine.arguments.contains("--capture-history") else { return }
    let view = controller.content.view
    view.layoutSubtreeIfNeeded()
    if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "/private/tmp/history-\(name).png"))
    }
}
