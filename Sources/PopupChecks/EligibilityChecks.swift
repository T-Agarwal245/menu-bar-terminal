import AppKit
import PopupUI
import TerminalCore

@MainActor private func snapshotFiles(_ root: URL) throws -> Set<String> {
    guard FileManager.default.fileExists(atPath: root.path) else { return [] }
    return Set(try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "snapshot" }.map(\.lastPathComponent))
}

@MainActor private func approveEligibility(_ controller: AppController) {
    descendants(controller.content.view).compactMap { $0 as? NSButton }
        .first { $0.identifier?.rawValue == "confirmation-approve" }!.performClick(nil)
}

@MainActor func checkEligibility(_ controller: AppController) async throws {
    let terminal = controller.terminal
    let persistence = controller.persistence
    var errors = 0
    controller.saveErrorHandler = { _ in errors += 1 }
    controller.showPopup()
    try await awaitCondition("Eligibility fixture starts idle") { terminal.session.activity == .idle }
    let baseline = try await persistence.savedSessions()
    let originalFiles = try snapshotFiles(persistence.root)
    check(baseline.isEmpty && originalFiles.isEmpty, "Eligibility fixture begins without archives or snapshot files")
    for _ in 0..<3 {
        let identity = terminal.session.identity
        controller.newSession()
        try await awaitCondition("Empty New session replaces its shell") { terminal.session.identity != identity && terminal.session.activity == .idle && !terminal.isReplacing }
        let records = try await persistence.savedSessions()
        let files = try snapshotFiles(persistence.root)
        check(records == baseline && files == originalFiles, "Repeated empty New session leaves all records and files unchanged")
    }
    var identity = terminal.session.identity
    controller.archiveSession()
    try await awaitCondition("Manual empty archival finishes without a record") { terminal.session.identity != identity && terminal.session.activity == .idle && !terminal.isReplacing }
    identity = terminal.session.identity
    terminal.send("exit\n")
    try await awaitCondition("Exit before completing a command starts fresh") { terminal.session.identity != identity && terminal.session.activity == .idle && !terminal.isReplacing }
    controller.closePopup(restoringFocus: false)
    try await Task.sleep(for: .milliseconds(150))
    let emptyHidden = try await persistence.savedSessions()
    let emptyFiles = try snapshotFiles(persistence.root)
    let emptyRecovered = try await SessionPersistence(root: persistence.root).savedSessions()
    check(emptyHidden == baseline && emptyRecovered == baseline && emptyFiles == originalFiles,
          "Empty manual archival, exit, hiding, and recovery create no durable archive")
    controller.showPopup()
    try await awaitCondition("Empty source returns to popup") { terminal.isAttached }

    terminal.send("print FIRST_'PARTIAL'; sleep 30\n")
    try await awaitCondition("First command has visible unfinished output") {
        terminal.session.currentCommand != nil && terminal.displayText.contains("FIRST_PARTIAL")
    }
    let runningID = terminal.session.identity
    controller.newSession()
    check(controller.content.isConfirming && controller.content.confirmationDetail?.contains("Nothing from this session will be archived") == true,
          "New session warns that the first running command will leave no archive")
    check(descendants(controller.content.view).compactMap { $0 as? NSTextField }.contains { $0.stringValue == "Nothing from this session will be archived." },
          "The no-archive warning is visible, not just accessibility text")
    controller.content.cancelConfirmation()
    check(terminal.session.identity == runningID && terminal.session.currentCommand != nil, "Cancel preserves the first running task")
    await persistence.injectFailure(.beforeCommit)
    controller.newSession(); approveEligibility(controller)
    try await awaitCondition("Unused-checkpoint disposal failure is reported") { errors > 0 && !terminal.isReplacing }
    check(terminal.session.identity == runningID && terminal.session.pid > 0, "Disposal failure preserves the live source for retry")
    await persistence.injectFailure(nil)
    controller.newSession(); approveEligibility(controller)
    try await awaitCondition("Confirmed first task is discarded before new shell") { terminal.session.identity != runningID && terminal.session.activity == .idle && !terminal.isReplacing }
    let afterFirst = try await persistence.savedSessions()
    let firstFiles = try snapshotFiles(persistence.root)
    check(afterFirst == baseline && firstFiles == originalFiles, "First-task replacement discards partial output without any archive or file")

    terminal.send("true\n")
    try await awaitCondition("Outputless command completes and saves") { terminal.session.activity == .idle && terminal.session.lastCommand?.text == "true" && persistence.successfulWrites > 0 }
    try await persistence.flush()
    let completedID = terminal.logicalIdentity
    let completed = try await persistence.savedSessions().first { $0.id == completedID }!
    check(completed.archiveEligible && completed.result == 0, "A completed command needs no printed output to qualify")
    terminal.send("print LATER_'PARTIAL'; sleep 30\n")
    try await awaitCondition("Later command has unfinished output") { terminal.session.currentCommand != nil && terminal.displayText.contains("LATER_PARTIAL") }
    controller.newSession(); approveEligibility(controller)
    try await awaitCondition("Later running task replaces after preserving completed work") { terminal.logicalIdentity != completedID && terminal.session.activity == .idle && !terminal.isReplacing }
    let archived = try await persistence.savedSessions()
    check(archived.count == 1 && archived[0].id == completedID && archived[0].archived && archived[0].snapshot == completed.snapshot && archived[0].title == "true",
          "New session preserves only the previous completed command, without later partial or shutdown output")
    let archivedFiles = try snapshotFiles(persistence.root)
    check(archivedFiles.count == 1, "Completed-state replacement retains exactly one snapshot file")

    for useReopenLast in [false, true] {
        let before = try await persistence.savedSessions()
        let files = try snapshotFiles(persistence.root)
        let sourceIdentity = terminal.session.identity
        terminal.send("print SWITCH_'PARTIAL'; sleep 30\n")
        try await awaitCondition("Switch fixture first task has output") { terminal.session.currentCommand != nil && terminal.displayText.contains("SWITCH_PARTIAL") }
        if useReopenLast { controller.content.onReopenLast?() }
        else { controller.content.showHistory(); controller.activateArchive(completedID) }
        try await awaitCondition("Archive switching requests first-task confirmation") { controller.content.isConfirming }
        check(controller.content.confirmationDetail?.contains("Nothing from this session will be archived") == true,
              "Both archive routes explain no source archive")
        controller.content.cancelConfirmation()
        check(terminal.session.identity == sourceIdentity && terminal.session.currentCommand != nil, "Archive cancellation retains the first running task")
        if useReopenLast { controller.content.onReopenLast?() } else { controller.activateArchive(completedID) }
        try await awaitCondition("Archive switch confirmation can be retried") { controller.content.isConfirming }
        approveEligibility(controller)
        try await awaitCondition("First-task archive switch finishes") { terminal.logicalIdentity == completedID && terminal.session.activity == .idle && !terminal.isReplacing }
        let after = try await persistence.savedSessions()
        let afterFiles = try snapshotFiles(persistence.root)
        let recovered = try await SessionPersistence(root: persistence.root).savedSessions()
        check(after == before && recovered == before && afterFiles == files,
              "History and Reopen last discard the whole unused source without changing any durable archive or file")
        // Existing retained history remains eligible despite an interrupted first NEW command.
        terminal.send("print REOPENED_'PARTIAL'; sleep 30\n")
        try await awaitCondition("Reopened first new command runs") { terminal.session.currentCommand != nil && terminal.displayText.contains("REOPENED_PARTIAL") }
        controller.newSession(); approveEligibility(controller)
        try await awaitCondition("Reopened interrupted task retires") { terminal.logicalIdentity != completedID && terminal.session.activity == .idle && !terminal.isReplacing }
        let retained = try await persistence.savedSessions()
        check(retained.count == 1 && retained[0].id == completedID && retained[0].snapshot == completed.snapshot && retained[0].title == "true",
              "Interrupted first new command preserves useful reopened history without a duplicate or partial output")
    }
    controller.stop()

    for running in [false, true] {
        let root = persistence.root.appendingPathComponent(running ? "first-command-quit" : "empty-quit")
        let adapter = TerminalAdapter()
        let saves = SessionPersistence(root: root)
        adapter.persistence = saves
        adapter.start()
        try await awaitCondition("Quit eligibility source starts idle") { adapter.session.activity == .idle }
        adapter.saveOnHide()
        if running {
            adapter.send("print QUIT_'PARTIAL'; sleep 30\n")
            try await awaitCondition("Quit first command has partial output") { adapter.session.currentCommand != nil && adapter.displayText.contains("QUIT_PARTIAL") }
        }
        try await adapter.prepareQuit()
        await withCheckedContinuation { continuation in adapter.stop { continuation.resume() } }
        let records = try await saves.savedSessions()
        let recovered = try await SessionPersistence(root: root).savedSessions()
        let files = try snapshotFiles(root)
        check(records.isEmpty && recovered.isEmpty && files.isEmpty,
              "Empty and first-command quit create no archives, including after reopening storage")
    }
    print("PASS: Shared archive eligibility checks complete")
}
