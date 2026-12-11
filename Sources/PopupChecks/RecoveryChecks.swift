import AppKit
import PopupUI
import TerminalCore

final class RecoveryCheckClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value = Date()
    func now() -> Date { lock.lock(); defer { lock.unlock() }; return value }
    func advance(_ interval: TimeInterval) { lock.lock(); defer { lock.unlock() }; value += interval }
}

@MainActor func checkRecovery(_ controller: AppController, clock: RecoveryCheckClock) async throws {
    let shellRoot = FileManager.default.temporaryDirectory.appendingPathComponent("recovery-shell-\(UUID())")
    try FileManager.default.createDirectory(at: shellRoot, withIntermediateDirectories: true)
    try "PS1='recovery> '\nRPS1=''\n".write(to: shellRoot.appendingPathComponent(".zshrc"), atomically: true, encoding: .utf8)
    var environment = ProcessInfo.processInfo.environment
    environment["ZDOTDIR"] = shellRoot.path
    controller.terminal.launchSession = { [weak terminal = controller.terminal] in
        try terminal?.session.start(environment: environment)
    }
    defer {
        controller.terminal.launchSession = nil
        controller.stop()
        try? FileManager.default.removeItem(at: shellRoot)
    }
    controller.saveErrorHandler = { _ in }
    controller.showPopup()
    let terminal = controller.terminal, persistence = controller.persistence, content = controller.content
    try await awaitCondition("Recovery fixture reaches prompt") {
        if !controller.popover.isShown { controller.showPopup() }
        return terminal.session.promptInputEmpty == true && controller.popover.isShown
    }
    // This fixture exercises recovery controls. Keep real desktop clicks from
    // cancelling its inline bulk choice; dedicated popup checks own dismissal.
    content.onSessionMenuTracking?(true)
    defer { content.onSessionMenuTracking?(false) }
    let size = controller.popover.contentSize, pid = terminal.session.pid, identity = terminal.session.identity
    func button(_ id: String) throws -> NSButton {
        guard let button = descendants(content.view).compactMap({ $0 as? NSButton }).first(where: { $0.identifier?.rawValue == id }) else {
            throw NSError(domain: "RecoveryChecks: missing control \(id)", code: 1)
        }
        return button
    }
    func seed(_ title: String) async throws -> UUID {
        let value = SavedSession(id: UUID(), directory: "/tmp", title: title, result: 0, archived: true,
                                 snapshot: Data(), searchableText: "")
        persistence.checkpointSaved(value, snapshot: RenderedSnapshot(rows: []), archived: true)
        try await persistence.flush()
        return value.id
    }
    let older = try await seed("OLDER_ARCHIVE")
    let newer = try await seed("NEWER_ARCHIVE")
    let starred = try await seed("STARRED_ARCHIVE")
    try await persistence.setStar(starred, starred: true, requireArchive: true)
    content.onHistory?()
    try await awaitCondition("History reconciles before presentation") { content.isShowingHistory && content.historyItems.count == 3 }
    let originalOrder = content.historyItems.map(\.id)
    func delete(_ title: String) throws {
        guard let button = descendants(content.view).compactMap({ $0 as? NSButton }).first(where: { $0.accessibilityLabel() == "Move to Recently deleted: " + title }) else {
            throw NSError(domain: "RecoveryChecks: missing Delete", code: 1)
        }
        button.performClick(nil)
    }
    try delete("OLDER_ARCHIVE")
    try await awaitCondition("Delete moves archive to recovery") { content.recentlyDeletedItems.map(\.id) == [older] && content.historyItems.count == 2 && !content.isHistoryBusy }
    check(!content.recoveryExpanded, "Recently deleted starts collapsed")
    let disclosureTitle = try button("recovery-disclosure").title
    check(disclosureTitle.contains("(1)"), "Collapsed recovery shows count")
    let collapsedDeleteEnabled = try button("recovery-delete-all").isEnabled
    check(collapsedDeleteEnabled, "Recovery Delete all works while collapsed")
    try captureRecovery(content, name: "collapsed")
    try button("recovery-disclosure").performClick(nil)
    content.view.layoutSubtreeIfNeeded()
    let ordinaryTitle = descendants(content.view).compactMap { $0 as? NSButton }.first { $0.title == "NEWER_ARCHIVE" }!
    check(ordinaryTitle.frame.width > 150, "History titles retain readable space beside controls")
    check(!descendants(content.view).compactMap { $0 as? NSButton }.contains { $0.accessibilityLabel() == "Star OLDER_ARCHIVE" }, "Recovery row exposes no Star control")
    try captureRecovery(content, name: "expanded")
    terminal.send("draft remains intact")
    try await awaitCondition("Current draft is captured") { terminal.session.promptInputEmpty == false }
    let display = terminal.displayText
    try button("recovery-restore-\(older)").performClick(nil)
    try await awaitCondition("Restore returns item to ordinary History") { content.recentlyDeletedItems.isEmpty && content.historyItems.count == 3 && !content.isHistoryBusy }
    check(content.historyItems.map(\.id) == originalOrder, "Restore preserves archive ordering")
    check(terminal.session.pid == pid && terminal.session.identity == identity && terminal.displayText == display, "Restore leaves current shell and draft intact")
    check(!descendants(content.view).compactMap { $0 as? NSButton }.contains { $0.identifier?.rawValue == "recovery-disclosure" }, "Empty recovery section is hidden")
    try delete("OLDER_ARCHIVE")
    try await awaitCondition("Delete again prepares recovery purge") { content.recentlyDeletedItems.count == 1 && !content.isHistoryBusy }
    let recoveryDeadline = content.recentlyDeletedItems.first!.deleteAfter
    try button("archive-delete-all").performClick(nil)
    let permanentTitle = try button("bulk-deletion-confirm").title
    check(!content.bulkRecoveryEnabled && permanentTitle == "Delete permanently", "Bulk deletion defaults to clearly labeled permanent outcome")
    try button("bulk-recovery-option").performClick(nil)
    let recoverableTitle = try button("bulk-deletion-confirm").title
    check(content.bulkRecoveryEnabled && recoverableTitle == "Move to Recently deleted", "Recovery option clearly changes the outcome")
    try captureRecovery(content, name: "bulk")
    try button("bulk-deletion-cancel").performClick(nil)
    try button("archive-delete-all").performClick(nil)
    check(!content.bulkRecoveryEnabled, "Each bulk presentation resets recovery off")
    try button("bulk-deletion-confirm").performClick(nil)
    try await awaitCondition("Permanent bulk deletes ordinary unstarred only") { content.historyItems.map(\.id) == [starred] && !content.isHistoryBusy }
    check(content.recentlyDeletedItems.first?.id == older && content.recentlyDeletedItems.first?.deleteAfter == recoveryDeadline, "Ordinary bulk deletion leaves existing recovery untouched")
    let removed = await persistence.stableSave(newer)
    check(removed == nil, "Default bulk removal is permanent")
    try button("recovery-delete-all").performClick(nil)
    try await awaitCondition("Collapsed recovery Delete all empties only its section") { content.recentlyDeletedItems.isEmpty && !content.isHistoryBusy }
    check(content.historyItems.map(\.id) == [starred], "Recovery Delete all preserves ordinary starred archives")
    let firstBulk = try await seed("BULK_ONE"), secondBulk = try await seed("BULK_TWO")
    controller.refreshHistory()
    try await awaitCondition("Bulk recovery fixtures visible") { content.historyItems.count == 3 }
    try button("archive-delete-all").performClick(nil)
    try button("bulk-recovery-option").performClick(nil)
    try button("bulk-deletion-confirm").performClick(nil)
    try await awaitCondition("Recoverable bulk moves both archives") { content.recentlyDeletedItems.count == 2 && !content.isHistoryBusy }
    check(Set(content.recentlyDeletedItems.map(\.id)) == Set([firstBulk, secondBulk]), "Recoverable bulk affects all unstarred ordinary archives")
    check(Set(content.recentlyDeletedItems.compactMap(\.deleteAfter)).count == 1, "Bulk recovery uses a common deadline")
    try button("recovery-disclosure").performClick(nil)
    try button("recovery-purge-\(firstBulk)").performClick(nil)
    try await awaitCondition("Individual purge removes only selected recovery archive") { content.recentlyDeletedItems.map(\.id) == [secondBulk] && !content.isHistoryBusy }
    clock.advance(TranscriptStore.recoveryWindow)
    NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
    try await awaitCondition("Wake cleans overdue recovery and updates UI") { content.recentlyDeletedItems.isEmpty && content.historyItems.map(\.id) == [starred] }
    check(controller.popover.isShown && controller.popover.contentSize == size, "Recovery controls preserve popup visibility and dimensions")
    check(terminal.session.pid == pid && terminal.session.identity == identity && terminal.displayText == display, "Bulk actions and cleanup preserve current shell and draft")
    print("PASS: Archive deletion recovery native checks complete")
}

@MainActor private func captureRecovery(_ content: PopupViewController, name: String) throws {
    guard CommandLine.arguments.contains("--capture-recovery") else { return }
    let view = content.view
    view.layoutSubtreeIfNeeded()
    if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let rendered = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: bitmap.pixelsWide, pixelsHigh: bitmap.pixelsHigh,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        let context = NSGraphicsContext(bitmapImageRep: rendered)!
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(bitmap.pixelsWide) / view.bounds.width,
                                  y: CGFloat(bitmap.pixelsHigh) / view.bounds.height)
        NSColor.windowBackgroundColor.setFill()
        NSBezierPath(rect: view.bounds).fill()
        bitmap.draw(in: view.bounds)
        try rendered.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "/private/tmp/recovery-\(name).png"))
    }
}
