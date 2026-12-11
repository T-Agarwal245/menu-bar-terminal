import AppKit
import Darwin
import PopupUI
import TerminalCore

@MainActor private func sampleSearchResources(_ phase: String, seconds: Double = 2) async throws {
    var before = rusage(), after = rusage()
    getrusage(RUSAGE_SELF,&before)
    let start = Date()
    try await Task.sleep(for:.seconds(seconds))
    getrusage(RUSAGE_SELF,&after)
    func cpu(_ value: rusage) -> Double {
        Double(value.ru_utime.tv_sec+value.ru_stime.tv_sec) + Double(value.ru_utime.tv_usec+value.ru_stime.tv_usec)/1_000_000
    }
    print("SEARCH_RESOURCE phase=\(phase) seconds=\(Date().timeIntervalSince(start)) cpu_percent_one_core=\((cpu(after)-cpu(before))/Date().timeIntervalSince(start)*100) resident_mib=\(Double(residentBytes())/1048576)")
}

@MainActor private func captureSearchView(_ content: PopupViewController, name: String) throws {
    content.view.layoutSubtreeIfNeeded()
    guard let bitmap = content.view.bitmapImageRepForCachingDisplay(in:content.view.bounds) else { return }
    content.view.cacheDisplay(in:content.view.bounds,to:bitmap)
    if let png = bitmap.representation(using:.png,properties:[:]) {
        let root = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        try png.write(to:root.appendingPathComponent(".build/search-\(name).png"))
    }
}

@MainActor func checkSearch(_ controller: AppController, clock: RecoveryCheckClock) async throws {
    let shellRoot = FileManager.default.temporaryDirectory.appendingPathComponent("search-shell-\(UUID())")
    try FileManager.default.createDirectory(at:shellRoot,withIntermediateDirectories:true)
    try "PS1='search> '\nRPS1=''\n".write(to:shellRoot.appendingPathComponent(".zshrc"),atomically:true,encoding:.utf8)
    var environment = ProcessInfo.processInfo.environment; environment["ZDOTDIR"] = shellRoot.path
    controller.terminal.launchSession = { [weak terminal = controller.terminal] in try terminal?.session.start(environment:environment) }
    defer { controller.stop(); try? FileManager.default.removeItem(at:shellRoot) }
    controller.saveErrorHandler = { message in print("SEARCH_SAVE_ERROR \(message)") }
    controller.showPopup()
    let terminal = controller.terminal, content = controller.content, persistence = controller.persistence
    try await awaitCondition("Search fixture reaches prompt") {
        if !controller.popover.isShown { controller.showPopup() }
        return controller.popover.isShown && terminal.session.promptInputEmpty == true
    }
    terminal.keepIdle = true
    let size = controller.popover.contentSize, identity = terminal.session.identity, pid = terminal.session.pid
    let fg = RenderedSnapshot.RGB(red:65535,green:10000,blue:10000), bg = RenderedSnapshot.RGB(red:0,green:0,blue:0)
    var selected: UUID!
    for i in 0..<125 {
        let snapshot = RenderedSnapshot(rows:(0..<40).map { row in
            RenderedSnapshot.Row(runs:[.init(text:"epoch \(row) Training loss 0.03 job \(i) src/main.swift --dry-run",foreground:fg,background:bg)])
        })
        let value = SavedSession(id:UUID(),directory:"/tmp",title:"python train.py job\(i)",result:0,archived:true,snapshot:Data(),searchableText:"")
        if i == 124 { selected = value.id }
        persistence.checkpointSaved(value,snapshot:snapshot,archived:true); try await persistence.flush()
    }
    controller.showPopup()
    try await awaitCondition("Popup is visible before History interaction") {
        if !controller.popover.isShown { controller.showPopup() }
        return controller.popover.isShown
    }
    content.onHistory?()
    try await awaitCondition("History initially loads one bounded batch") { content.isShowingHistory && content.historyItems.count == 40 }
    check(content.hasMoreHistory,"History exposes internal continuation without page controls")
    content.onMoreHistory?()
    try await awaitCondition("History appends next batch") { content.historyItems.count == 80 }
    let searchStart = Date()
    content.setSearchQuery("trn los")
    try await awaitCondition("Fuzzy abbreviation results arrive") { content.historyQuery == "trn los" && content.historyItems.count == 40 }
    print("SEARCH_UI latency_with_debounce_ms=\(Date().timeIntervalSince(searchStart)*1000) archives=125 rows_each=40")
    content.setSearchQuery("no_such_result"); content.setSearchQuery("traning loss")
    try await awaitCondition("Newest query wins and typo results arrive") { content.historyQuery == "traning loss" && content.historyItems.count == 40 }
    // Wait beyond the debounce so assertions observe the completed newest request.
    try await Task.sleep(for:.milliseconds(450))
    check(content.historyItems.count == 40,"Superseded query never replaces current results")
    let snippets = descendants(content.view).compactMap { $0 as? NSTextField }.filter { $0.identifier?.rawValue.hasPrefix("search-snippet-") == true }
    check(!snippets.isEmpty && snippets[0].stringValue.contains("Training loss"),"Search result shows a matching original-text snippet")
    try captureSearchView(content,name:"results")
    let historyScroll = descendants(content.view).compactMap { $0 as? NSScrollView }.first { $0.documentView is NSStackView }!
    historyScroll.contentView.scroll(to:NSPoint(x:0,y:180)); historyScroll.reflectScrolledClipView(historyScroll.contentView)
    let savedScroll = historyScroll.contentView.bounds.origin
    let order = content.historyItems.map(\.id)
    controller.showPopup()
    try await awaitCondition("Popup is visible before Details interaction") {
        if !controller.popover.isShown { controller.showPopup() }
        return controller.popover.isShown
    }
    controller.inspectArchive(selected)
    try await awaitCondition("Details displays without shell activation") { content.isShowingDetails }
    print("SEARCH_IDENTITY original=\(identity)/\(pid) current=\(terminal.session.identity)/\(terminal.session.pid) popup=\(controller.popover.isShown)")
    check(terminal.session.identity == identity && terminal.session.pid == pid,"Details preserves the current live shell")
    check(controller.popover.contentSize == size,"Details keeps the popup size")
    let details = descendants(content.view).compactMap { $0 as? NSTextView }.first { $0.accessibilityLabel() == "Retained archive output" }!
    check(details.string.contains("Training loss") && details.isSelectable && !details.isEditable,"Details renders selectable read-only retained output")
    details.setSelectedRange(NSRange(location:0,length:5)); details.copy(nil)
    check(NSPasteboard.general.string(forType:.string) == "epoch","Details supports selected-output copy")
    if let copy = descendants(content.view).compactMap({ $0 as? NSButton }).first(where:{ $0.identifier?.rawValue == "details-copy-all" }) { copy.performClick(nil) }
    check(NSPasteboard.general.string(forType:.string)?.contains("Training loss") == true,"Copy all uses retained archive output")
    try captureSearchView(content,name:"details")
    content.leaveDetails()
    check(content.historyQuery == "traning loss" && content.historyItems.map(\.id) == order,"Back preserves query and result order")
    check(abs(historyScroll.contentView.bounds.origin.y-savedScroll.y)<1,"Back restores the History scroll position")
    try await persistence.setStar(selected,starred:true,requireArchive:true)
    controller.inspectArchive(selected)
    try await awaitCondition("Starred Details opens") { content.isShowingDetails }
    let metadata = descendants(content.view).compactMap { $0 as? NSTextView }.first { $0.accessibilityLabel() == "Archive metadata and retention" }!
    check(metadata.string.contains("Kept indefinitely"),"Starred Details shows indefinite retention")
    content.leaveDetails()
    try await persistence.setStar(selected,starred:false,requireArchive:true)
    // Drive actual route exits across an elapsed deadline without waiting a week.
    clock.advance(TranscriptStore.retention-1)
    controller.showPopup()
    try await awaitCondition("Popup is visible before Details interaction") {
        if !controller.popover.isShown { controller.showPopup() }
        return controller.popover.isShown
    }
    controller.inspectArchive(selected)
    try await awaitCondition("Near-expiry Details opens") { content.isShowingDetails }
    clock.advance(2)
    _ = try await persistence.reconcileRetention()
    check(content.isShowingDetails,"Inspection remains available after its unchanged deadline")
    let reopen = descendants(content.view).compactMap { $0 as? NSButton }.first { $0.identifier?.rawValue == "details-reopen" }!
    reopen.performClick(nil)
    try await awaitCondition("Expired Reopen leaves Details") { !content.isShowingDetails }
    try await Task.sleep(for:.milliseconds(150))
    let remainingAfterReopen = try await persistence.savedSessions()
    check(!remainingAfterReopen.contains { $0.id == selected },"Expired Reopen releases protection and removes the archive")
    check(terminal.session.identity == identity && terminal.session.pid == pid,"Expired Reopen preserves current work")
    func seedExitFixture(_ title: String) async throws -> UUID {
        let value = SavedSession(id:UUID(),directory:"/tmp",title:title,result:0,archived:true,snapshot:Data(),searchableText:"")
        let snapshot = RenderedSnapshot(rows:[.init(runs:[.init(text:"training loss",foreground:fg,background:bg)])])
        persistence.checkpointSaved(value,snapshot:snapshot,archived:true); try await persistence.flush()
        return value.id
    }
    let backID = try await seedExitFixture("Back expiry")
    controller.inspectArchive(backID)
    try await awaitCondition("Back expiry fixture opens") { content.isShowingDetails }
    clock.advance(TranscriptStore.retention+1)
    content.leaveDetails()
    try await Task.sleep(for:.milliseconds(150))
    let afterBack = try await persistence.savedSessions()
    check(!afterBack.contains { $0.id == backID },"Back immediately reconciles expired inspection")
    let dismissID = try await seedExitFixture("Dismissal expiry")
    controller.inspectArchive(dismissID)
    try await awaitCondition("Dismissal expiry fixture opens") { content.isShowingDetails }
    clock.advance(TranscriptStore.retention+1)
    controller.closePopup(restoringFocus:false)
    try await Task.sleep(for:.milliseconds(150))
    let afterDismiss = try await persistence.savedSessions()
    check(!afterDismiss.contains { $0.id == dismissID },"Popup dismissal releases expired inspection")
    controller.showPopup()
    try await awaitCondition("Popup returns after expiry checks") { controller.popover.isShown }
    content.showTerminal()
    terminal.send("printf 'stable completed output\\n'\n")
    try await awaitCondition("Completed baseline is saved") { terminal.session.lastCommand?.text.contains("stable completed") == true && terminal.session.promptInputEmpty == true && !persistence.hasUnsavedOutput }
    let baselineWrites = persistence.successfulWrites
    terminal.send("for i in {1..12000}; do printf 'training loss partial-%s\\n' $i; done; for n in {1..30}; do printf 'tick-%s\\n' $n; sleep 0.1; done; sleep 2; printf 'AFTER_EXPORT\\n'\n")
    try await awaitCondition("Verbose running output drains") { terminal.session.activity != .idle && terminal.displayText.contains("partial-12000") }
    let captureStart = Date(), captured = terminal.captureExportSnapshot()
    print("SEARCH_CAPTURE rows=\(captured.rows.count) milliseconds=\(Date().timeIntervalSince(captureStart)*1000)")
    let exported = captured.retainedText
    let exportFile = shellRoot.appendingPathComponent("output.txt")
    try await OutputExport.write(exported,to:exportFile)
    let exportedFile = try String(contentsOf:exportFile,encoding:.utf8)
    check(exportedFile == exported && !exportedFile.contains("\u{1b}"),"Text file export preserves readable output without control sequences")
    check(captured.rows.count <= 2000 && exported.contains("partial-12000"),"Live export captures the newest bounded partial output")
    check(!exported.contains("partial-1\n"),"Discarded verbose rows are absent from export")
    // The echoed command contains AFTER_EXPORT already; test for a separate emitted row.
    check(!exported.contains("\nAFTER_EXPORT\n"),"Export excludes output not yet emitted")
    check(persistence.successfulWrites == baselineWrites,"Export does not replace the durable completion checkpoint")
    let liveInspection = try await seedExitFixture("Inspect while running")
    content.onHistory?()
    try await awaitCondition("History opens while command runs") { content.isShowingHistory }
    controller.inspectArchive(liveInspection)
    try await awaitCondition("Details opens while command runs") { content.isShowingDetails }
    check(terminal.session.pid == pid && terminal.session.activity != .idle,"Details does not interrupt running work")
    content.leaveDetails(); content.showTerminal()
    terminal.keepIdle = true; controller.closePopup(restoringFocus:false)
    try await sampleSearchResources("hidden-output")
    try await awaitCondition("Command continues after capture") { terminal.session.promptInputEmpty == true && terminal.displayText.contains("\nAFTER_EXPORT") }
    check(captured.retainedText == exported,"Captured export stays immutable after later output")
    try await persistence.flush()
    try await Task.sleep(for:.milliseconds(500))
    try await sampleSearchResources("hidden-idle",seconds:3)
    controller.showPopup()
    try await awaitCondition("Terminal reopens after measurements") { controller.popover.isShown }
    try await sampleSearchResources("visible-idle",seconds:3)
    try captureSearchView(content,name:"terminal")
    check(terminal.session.pid == pid,"Search, inspection, and export do not restart running work")
}
