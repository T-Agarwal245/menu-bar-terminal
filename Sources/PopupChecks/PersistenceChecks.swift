import AppKit
import PopupUI
import TerminalCore

@MainActor func checkPersistence(_ controller: AppController) async throws {
    let adapter = controller.terminal
    let persistence = controller.persistence
    var errors = 0
    controller.saveErrorHandler = { _ in errors += 1 }
    controller.showPopup()
    try await awaitCondition("Persistence fixture reaches idle") { adapter.session.activity == .idle }
    adapter.send("print SAVED_A\n")
    try await awaitCondition("Completed command saves automatically") { persistence.successfulWrites >= 1 }
    try await persistence.flush()
    let identity = adapter.session.identity
    var saved = try await persistence.savedSessions().first { $0.id == identity }!
    let savedA = try RenderedSnapshot.decode(saved.snapshot)
    check(savedA.retainedText.contains("SAVED_A"), "Saved snapshot includes completed output")
    let count = persistence.successfulWrites
    adapter.send("print UNSAVED_B; sleep 30\n")
    try await awaitCondition("Next command is running") { adapter.session.currentCommand?.contains("UNSAVED_B") == true }
    controller.closePopup(restoringFocus: false)
    try await Task.sleep(for: .milliseconds(400))
    check(persistence.successfulWrites == count && adapter.session.pid > 0, "Hiding running work neither saves nor stops it")
    saved = try await persistence.savedSessions().first { $0.id == identity }!
    check(!String(decoding: saved.snapshot, as: UTF8.self).contains("UNSAVED_B"), "Running output cannot contaminate last completed save")
    controller.confirmQuit = { false }
    check(controller.applicationShouldTerminate(NSApp) == .terminateCancel && adapter.session.pid > 0, "Cancel quit preserves running command")
    controller.confirmQuit = { true }
    var replied: Bool?
    controller.terminationReply = { replied = $0 }
    check(controller.applicationShouldTerminate(NSApp) == .terminateLater, "Approved quit awaits persistence and shutdown")
    check(controller.applicationShouldTerminate(NSApp) == .terminateLater, "Repeated quit cannot bypass an in-progress save or shutdown")
    try await awaitCondition("Approved quit completes") { replied == true }
    saved = try await persistence.savedSessions().first { $0.id == identity }!
    check(!String(decoding: saved.snapshot, as: UTF8.self).contains("UNSAVED_B"), "Confirmed quit excludes interrupted and shutdown output")
    controller.stop()

    let second = AppController(defaults: UserDefaults(suiteName: "PersistenceChecks.\(UUID())")!, storageRoot: persistence.root)
    second.saveErrorHandler = { _ in errors += 1 }
    second.start(); second.terminal.start()
    let recovered = try await second.persistence.savedSessions().first { $0.id == identity }!
    check(recovered.snapshot == saved.snapshot, "Restart recovers the same completed-command snapshot")
    try await awaitCondition("Second fixture reaches idle") { second.terminal.session.activity == .idle }
    let terminal = second.terminal
    let id = terminal.session.identity
    terminal.send("sleep 0.3; print HIDDEN_COMPLETE\n")
    try await awaitCondition("Hidden completion fixture starts") { terminal.session.currentCommand != nil }
    try await awaitCondition("Hidden command completion saves without opening") { second.persistence.successfulWrites >= 1 }
    check(!second.popover.isShown && terminal.session.pid > 0, "Hidden completion retains original shell without popup activation")
    let complete = try await second.persistence.savedSessions().first { $0.id == id }!
    let hiddenSnapshot = try RenderedSnapshot.decode(complete.snapshot)
    check(hiddenSnapshot.retainedText.contains("HIDDEN_COMPLETE"), "Hidden completion snapshot contains final output")

    await second.persistence.injectFailure(.beforeFile)
    terminal.send("print RETRY_ME\n")
    try await awaitCondition("Hidden completion failure surfaces shared error") { errors >= 1 }
    check(terminal.session.pid > 0, "Failed completion save retains live shell")
    await second.persistence.injectFailure(nil)
    terminal.retrySave()
    try await second.persistence.flush()
    let retried = try await second.persistence.savedSessions().first { $0.id == id }!
    check(retried.title == "print RETRY_ME", "Retry saves failed completion metadata")

    await second.persistence.injectFailure(.beforeFile)
    second.confirmNewSession = { true }
    second.newSession()
    try await awaitCondition("Replacement pre-save failure is retryable") { errors >= 2 && !terminal.isReplacing }
    check(terminal.session.identity == id && terminal.session.pid > 0, "Failed replacement pre-save leaves original shell alive")
    await second.persistence.injectFailure(nil)
    terminal.retrySave(); try await second.persistence.flush()
    second.newSession()
    try await awaitCondition("Successful replacement archives before starting fresh") {
        terminal.session.identity != id && terminal.session.activity == .idle && !terminal.isReplacing
    }
    let archived = try await second.persistence.savedSessions().first { $0.id == id }!
    check(archived.archived, "Replacement commits archive")

    terminal.send("(sleep 0.3; print BACKGROUND_'DONE') &\n")
    try await awaitCondition("Background job is tracked") { terminal.session.activity == .running }
    try await awaitCondition("Background job completes") { terminal.session.activity == .idle }
    try await second.persistence.flush()
    let backgroundSaved = try await second.persistence.savedSessions().first { $0.id == terminal.session.identity }!
    check(backgroundSaved.searchableText.contains("BACKGROUND_DONE"), "Background job exit saves its final output without polling")

    let finalFailureId = terminal.session.identity
    await second.persistence.injectFailure(.beforeFile)
    let errorsBeforeFinal = errors
    second.newSession()
    try await awaitCondition("Required replacement archive failure retains live output") {
        errors > errorsBeforeFinal && terminal.session.pid > 0 && !terminal.isSavingTransition
    }
    check(terminal.session.identity == finalFailureId, "Failed archival cannot stop or replace the source")
    await second.persistence.injectFailure(nil)
    terminal.retrySave(); try await second.persistence.flush()
    second.newSession()
    try await awaitCondition("Replacement retry commits before fresh shell") {
        terminal.session.identity != finalFailureId && terminal.session.activity == .idle && !terminal.isReplacing
    }
    terminal.send("print IDLE_HIDE_COMPLETED\n")
    try await awaitCondition("Idle-hide failure source has completed work") { terminal.session.activity == .idle && terminal.session.lastCommand != nil }
    try await second.persistence.flush()

    second.showPopup()
    try await awaitCondition("Idle-hide failure fixture opens") { second.popover.isShown }
    await second.persistence.injectFailure(.diskFull)
    let hideErrors = errors
    second.closePopup(restoringFocus: false)
    try await awaitCondition("Idle-hide failure shows shared error") { errors > hideErrors }
    check(terminal.session.pid > 0, "Idle-hide failure retains the shell")
    replied = nil
    second.terminationReply = { replied = $0 }
    check(second.applicationShouldTerminate(NSApp) == .terminateLater, "Idle quit awaits save")
    try await awaitCondition("Failed quit is cancelled without stopping work") { replied == false }
    check(terminal.session.pid > 0, "Failed quit retains current shell")
    await second.persistence.injectFailure(nil)
    terminal.retrySave(); try await second.persistence.flush()

    let probe = QuitAlertProbe()
    second.saveErrorHandler = nil
    await second.persistence.injectFailure(.beforeFile)
    let dismiss = Timer(timeInterval: 0.05, repeats: true) { _ in
        MainActor.assumeIsolated {
            if let window = NSApp.modalWindow, window.isVisible, let content = window.contentView,
               let button = descendants(content).compactMap({ $0 as? NSButton }).first(where: { $0.title == "Dismiss" }) {
                check(descendants(content).compactMap { $0 as? NSTextField }.contains { $0.stringValue == "Could not save terminal output" },
                      "Production save-error popup explains failure")
                probe.visible = true; probe.timer?.invalidate(); button.performClick(nil)
            } else if Date() > probe.deadline { probe.timer?.invalidate(); NSApp.abortModal() }
        }
    }
    probe.timer = dismiss
    RunLoop.main.add(dismiss, forMode: .modalPanel)
    terminal.send("print VISIBLE_SAVE_ERROR\n")
    try await awaitCondition("Hidden completion opens the production error popup") { probe.visible }
    dismiss.invalidate()
    check(!second.popover.isShown && terminal.session.pid > 0, "Error popup leaves hidden terminal alive")
    second.saveErrorHandler = { _ in errors += 1 }
    await second.persistence.injectFailure(nil)
    terminal.retrySave(); try await second.persistence.flush()

    let logWrites = second.persistence.successfulWrites
    let rendered = terminal.renderedBatches
    terminal.send("for i in {1..2500}; do print ROW_$i; done\n")
    try await awaitCondition("Large hidden log saves on completion") { second.persistence.successfulWrites > logWrites }
    let large = try await second.persistence.savedSessions().first { $0.id == terminal.session.identity }!
    let largeSnapshot = try RenderedSnapshot.decode(large.snapshot)
    check(largeSnapshot.rows.count == 2000 && largeSnapshot.retainedText.contains("ROW_2500"), "Durable snapshot retains newest 2000 colored rows")
    check(!large.searchableText.contains("ROW_1\n") && large.searchableText.contains("ROW_2500"), "Searchable text excludes discarded rows")
    check(terminal.renderedBatches == rendered, "Hidden logging and saving do not render batches")
    let restoredAdapter = TerminalAdapter()
    try restoredAdapter.restoreSnapshot(largeSnapshot)
    let host = NSView(frame: NSRect(x: 0, y: 0, width: 720, height: 400))
    restoredAdapter.attach(to: host)
    check(restoredAdapter.displayText.contains("ROW_2500") && restoredAdapter.session.pid == 0,
          "Disk codec restores saved output directly without executing historical work")
    restoredAdapter.stop()

    let exitId = terminal.session.identity
    await second.persistence.injectFailure(.beforeFile)
    let errorsBeforeExit = errors
    terminal.send("exit\n")
    try await awaitCondition("Explicit-exit save failure retains ended transcript") { errors > errorsBeforeExit && terminal.session.pid == 0 && !terminal.isSavingTransition }
    check(terminal.session.identity == exitId, "Failed exit archival delays fresh shell")
    await second.persistence.injectFailure(nil)
    terminal.retrySave()
    try await awaitCondition("Exit archival retry starts fresh only after save") { terminal.session.identity != exitId && terminal.session.activity == .idle }
    second.stop()
    try await checkAbruptPersistence(root: persistence.root)
    print("PASS: Persistence lifecycle and restart checks complete")
}

@MainActor func abruptPersistenceFixture(root: URL, running: Bool) async throws {
    let adapter = TerminalAdapter()
    let persistence = SessionPersistence(root: root)
    adapter.persistence = persistence
    adapter.start()
    try await awaitCondition("Abrupt fixture prompt") { adapter.session.activity == .idle }
    adapter.send("print ABRUPT_SAVED\n")
    try await awaitCondition("Abrupt fixture saved") { persistence.successfulWrites > 0 }
    try await persistence.flush()
    if running {
        adapter.send("print ABRUPT_UNSAVED; sleep 30\n")
        try await awaitCondition("Abrupt fixture command running") { adapter.session.currentCommand != nil }
        try await awaitCondition("Abrupt fixture partial output") { adapter.displayText.contains("ABRUPT_UNSAVED") }
    }
    // Bypass normal shutdown and all app/deinit save paths, like abrupt termination.
    Darwin._exit(0)
}

@MainActor func checkAbruptPersistence(root: URL) async throws {
    for running in [false, true] {
        let path = root.appendingPathComponent(running ? "abrupt-running" : "abrupt-idle")
        let process = Process()
        process.executableURL = Bundle.main.executableURL!
        process.arguments = ["--persistence-abrupt-fixture", path.path, running ? "running" : "idle"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        try await awaitCondition("Abrupt fixture exits without orderly shutdown") { !process.isRunning }
        check(process.terminationStatus == 0, "Abrupt fixture saved before terminating")
        let recovered = try await SessionPersistence(root: path).savedSessions()
        check(recovered.count == 1 && recovered[0].archived, "Interrupted live state becomes shell-free history")
        check(recovered[0].searchableText.contains("ABRUPT_SAVED") && !recovered[0].searchableText.contains("ABRUPT_UNSAVED"),
              running ? "Abrupt mid-command recovery excludes current output" : "Abrupt idle recovery preserves completed output")
    }
}
