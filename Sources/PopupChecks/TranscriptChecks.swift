import AppKit
import Darwin
import PopupUI
import TerminalCore

@MainActor func checkTranscript(_ controller: AppController) async throws {
    let passiveMarker = OfflineSnapshotParser(cols: 40, rows: 4)
    passiveMarker.feed("inline\u{1b}]133;P;k=i\u{7} prompt")
    check(passiveMarker.capture().rows[0].text.hasPrefix("inline prompt"), "Prompt boundary markers do not move the cursor or alter hook output")
    let parser = OfflineSnapshotParser(cols: 120, rows: 6)
    parser.feed("\u{1b}[38;2;230;20;30;48;2;12;34;56mERROR\u{1b}[0m\r\n\u{1b}[32mPASS\u{1b}[0m\r\nUnicode: 界 café e\u{301} 🐈\r\nmultiline result")
    let colored = parser.capture()
    check(colored.rows[0].runs[0].foreground == .init(red: 230 * 257, green: 20 * 257, blue: 30 * 257), "Resolved truecolor foreground survives capture")
    check(colored.rows[0].runs[0].background == .init(red: 12 * 257, green: 34 * 257, blue: 56 * 257), "Resolved background survives capture")
    check(colored.text.contains("Unicode: 界 café e\u{301} 🐈"), "Wide and combining Unicode survive capture")
    parser.feed("\u{1b}]4;2;rgb:11/22/33\u{7}\r\n\u{1b}[32mCUSTOM")
    let palette = parser.capture()
    let custom = palette.rows.flatMap(\.runs).first { $0.text.contains("CUSTOM") }!
    check(custom.foreground == .init(red: 0x1111, green: 0x2222, blue: 0x3333), "Customized ANSI palette resolves at capture")
    parser.feed("\u{1b}]4;2;rgb:aa/bb/cc\u{7}")
    check(custom.foreground == .init(red: 0x1111, green: 0x2222, blue: 0x3333), "Later palette changes do not reinterpret saved colors")

    let screens = OfflineSnapshotParser(cols: 80, rows: 6)
    screens.feed("normal before\u{1b}[?1049h\u{1b}[2J\u{1b}[HALTERNATE training result")
    check(screens.capture().text.contains("ALTERNATE training result"), "Capture during full-screen application uses active screen")
    screens.feed("\u{1b}[4;1Hresult below cursor\u{1b}[H")
    let fullScreenRestore = OfflineSnapshotParser(cols: 80, rows: 6)
    screens.capture().install(in: fullScreenRestore.view)
    check(fullScreenRestore.capture().text.contains("result below cursor"), "Full-screen results below the captured cursor remain viewable")
    screens.feed("\u{1b}[?1049l\r\nnormal after")
    let normal = screens.capture()
    check(normal.text.contains("normal before") && normal.text.contains("normal after") && !normal.text.contains("ALTERNATE"), "Exited alternate screen is discarded normally")

    let tail = OfflineSnapshotParser(cols: 40, rows: 4)
    for index in 0..<2_500 { tail.feed(String(format: "row-%04d\r\n", index)) }
    let capped = tail.capture()
    check(capped.rows.count == 2_000, "Saved cap includes screen rows rather than adding an extra screen")
    print("TAIL first=\(capped.rows.first!.text.debugDescription) last=\(capped.rows.last!.text.debugDescription)")
    check(capped.rows.first?.text.trimmingCharacters(in: .whitespaces) == "row-0501" && capped.text.contains("row-2499"), "Only newest rendered rows survive conversion")

    let wrappedSource = OfflineSnapshotParser(cols: 40, rows: 8)
    let wrappedText = String(repeating: "wrapped-", count: 16)
    wrappedSource.feed("before\r\n\r\n" + wrappedText)
    let wrappedTarget = OfflineSnapshotParser(cols: 80, rows: 8)
    wrappedSource.capture().install(in: wrappedTarget.view)
    wrappedTarget.view.selectAll(nil)
    // Native copy below also checks this wrapping behavior across the real popup.
    let wrappedRows = wrappedTarget.capture().rows
    check(wrappedRows[0].text.hasPrefix("before") && wrappedRows[1].text.trimmingCharacters(in: .whitespaces).isEmpty,
          "Intentional blank hard rows are retained")
    check(wrappedRows[2].text.hasPrefix(String(wrappedText.prefix(80))) && wrappedRows[3].isWrapped,
          "Previously soft-wrapped source rows reflow at the restored width")
    let wideTail = OfflineSnapshotParser(cols: 40, rows: 8)
    let wideRun = RenderedSnapshot.Run(text: String(repeating: "x", count: 400), foreground: .init(red: 1, green: 2, blue: 3), background: .init(red: 0, green: 0, blue: 0))
    let wideSaved = RenderedSnapshot(rows: repeatElement(RenderedSnapshot.Row(runs: [wideRun]), count: 2_000))
    check(wideSaved.install(in: wideTail.view) == 2_000, "Rewrapping cannot expand restored history beyond 2,000 rendered rows")

    let board = NSPasteboard.general
    let oldItems = board.pasteboardItems?.map { item in item.types.compactMap { type in item.data(forType: type).map { (type, $0) } } } ?? []
    defer {
        board.clearContents()
        let items = oldItems.map { pairs in let item = NSPasteboardItem(); for (type, data) in pairs { item.setData(data, forType: type) }; return item }
        board.writeObjects(items)
    }
    board.clearContents(); board.setString("transcript-clipboard-sentinel", forType: .string)
    let hostile = OfflineSnapshotParser(cols: 120, rows: 4)
    hostile.feed("readable before\u{1b}]52;c;aGlzdG9yaWNhbA==\u{7}\u{1b}]52;c;?\u{7}\u{1b}[6n\u{1b}[c\u{1b}]10;?\u{7}\u{1b}]777;notify;Old;Request\u{7}\u{1b}]1337;RequestAttention=yes\u{7}\u{1b}]8;;https://example.invalid/\u{7}link text\u{1b}]8;;\u{7}\r\nreadable after")
    let safe = hostile.capture()
    check(safe.text.contains("readable before") && safe.text.contains("readable after"), "Adversarial controls leave readable output")
    check(hostile.deniedReplies > 0 && hostile.deniedClipboardReads > 0 && hostile.deniedClipboardWrites > 0 && hostile.deniedExternalRequests > 0, "Offline parser denies replies, clipboard operations and external requests")
    check(board.string(forType: .string) == "transcript-clipboard-sentinel", "Historical controls never access system clipboard")
    let transferred = OfflineSnapshotParser(cols: 120, rows: 6)
    safe.install(in: transferred.view)
    check(transferred.capture().text.contains("readable before") && transferred.deniedReplies == 0
        && transferred.deniedClipboardReads == 0 && transferred.deniedExternalRequests == 0,
        "Direct saved-cell installation never invokes parser effects")
    check(board.string(forType: .string) == "transcript-clipboard-sentinel", "Installing saved cells leaves clipboard unchanged")
    let precise = RenderedSnapshot(rows: [.init(runs: [.init(text: "precise", foreground: .init(red: 0x1234, green: 0x5678, blue: 0x9abc), background: .init(red: 0x2345, green: 0x6789, blue: 0xabcd))])])
    precise.install(in: transferred.view)
    let preciseRun = transferred.capture().rows[0].runs[0]
    check(preciseRun.foreground == precise.rows[0].runs[0].foreground && preciseRun.background == precise.rows[0].runs[0].background,
          "Direct restoration preserves exact resolved 16-bit colors")

    let temporary = FileManager.default.temporaryDirectory.appendingPathComponent("transcript-fixture-\(UUID())")
    try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    let rc = temporary.appendingPathComponent(".zshrc")
    // Load the real user configuration before setting a deterministic assertion prompt.
    let userEnvironment = ProcessInfo.processInfo.environment
    let userConfigDirectory = userEnvironment["ZDOTDIR"] ?? NSHomeDirectory()
    let userRC = URL(fileURLWithPath: userConfigDirectory).appendingPathComponent(".zshrc").path
    let quotedUserRC = "'" + userRC.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    let restoreUserDirectory = userEnvironment["ZDOTDIR"].map { "export ZDOTDIR='" + $0.replacingOccurrences(of: "'", with: "'\"'\"'") + "'\n" } ?? "unset ZDOTDIR\n"
    let loadUserRC = restoreUserDirectory + "if [[ -r " + quotedUserRC + " ]]; then source " + quotedUserRC + "; fi\n"
    // A multiline prompt proves the entire old prompt is replaced, not just its last row.
    try (loadUserRC + "PROMPT=$'project\\nfixture> '\n").write(to: rc, atomically: true, encoding: .utf8)
    try "fixture\n".write(to: temporary.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
    for name in ["Sources", "Tests"] { try FileManager.default.createDirectory(at: temporary.appendingPathComponent(name), withIntermediateDirectories: true) }
    var environment = ProcessInfo.processInfo.environment
    environment["ZDOTDIR"] = temporary.path
    let fixtureEnvironment = environment
    let marker = temporary.appendingPathComponent("must-not-execute")
    let old = TerminalAdapter()
    try old.session.start(environment: fixtureEnvironment, directory: temporary.path, cols: old.dimensions.cols, rows: old.dimensions.rows)
    try await awaitCondition("Old shell reaches its prompt") { old.session.activity == .idle && old.displayText.contains("fixture>") }
    old.send("export TRANSCRIPT_OLD_ONLY=secret; /sbin/ping -c 30 127.0.0.1 &\n")
    try await awaitCondition("Old ping produces output") { old.displayText.contains("icmp_seq=") }
    old.send("(while true; do print 'training epoch result'; sleep 1; done) &\n")
    try await awaitCondition("Old training fixture produces output") { old.displayText.components(separatedBy: "training epoch result").count > 2 }
    old.send("printf '\\033]10;rgb:12/34/56\\007\\033]11;rgb:23/45/67\\007hidden defaults\\n'\n")
    try await awaitCondition("Hidden output updates default colors") { old.displayText.split(separator: "\n").contains { $0.trimmingCharacters(in: .whitespaces) == "hidden defaults" } }
    let oldSnapshot = old.captureSnapshot()
    let hiddenRun = oldSnapshot.rows.flatMap(\.runs).first { $0.text.trimmingCharacters(in: .whitespaces) == "hidden defaults" }!
    check(hiddenRun.foreground == .init(red: 0x1212, green: 0x3434, blue: 0x5656)
        && hiddenRun.background == .init(red: 0x2323, green: 0x4545, blue: 0x6767), "Hidden parser defaults resolve correctly without changing palette")
    old.stop()
    try await awaitCondition("Old shell and attached work stop before restoration") { old.session.isShutdownComplete }

    let listing = TerminalAdapter()
    try listing.session.start(environment: fixtureEnvironment, directory: temporary.path, cols: listing.dimensions.cols, rows: listing.dimensions.rows)
    try await awaitCondition("ls source shell reaches its prompt") { listing.session.activity == .idle && listing.displayText.contains("fixture>") }
    listing.send("ls\n")
    try await awaitCondition("Real ls fixture completes with a new prompt") {
        listing.session.activity == .idle && listing.displayText.contains("README.md")
            && listing.displayText.components(separatedBy: "fixture>").count >= 3
    }
    let listingSnapshot = listing.captureSnapshot()
    check(listingSnapshot.continuationRow != nil && listingSnapshot.continuationRow! < listingSnapshot.rows.count,
          "Capture locates the multiline prompt and omits unused screen padding on restore")
    listing.stop()
    try await awaitCondition("ls source shell ends before reopening") { listing.session.isShutdownComplete }
    controller.terminal.launchSession = {
        let dimensions = controller.terminal.dimensions
        try controller.terminal.session.start(environment: fixtureEnvironment, directory: temporary.path,
                                              cols: dimensions.cols, rows: dimensions.rows)
    }
    try controller.terminal.restoreSnapshot(listingSnapshot)
    controller.showPopup()
    try await awaitCondition("ls listing and fresh prompt share one terminal") {
        controller.popover.isShown && controller.terminal.session.activity == .idle
            && controller.terminal.displayText.contains("fixture>")
    }
    let savedFirstRow = controller.terminal.captureSnapshot().rows[0]
    check(savedFirstRow.runs.allSatisfy { $0.background == listingSnapshot.rows[0].runs[0].background },
          "Unused saved cells retain the normal terminal background")
    let restored = controller.terminal.displayText
    check(restored.contains("ls") && restored.contains("README.md") && restored.contains("Sources") && restored.contains("Tests"), "Reopening shows the real saved ls command and listing")
    check(restored.components(separatedBy: "fixture>").count == 3 && restored.components(separatedBy: "project").count == 3,
          "Multiline idle prompt is replaced without duplication")
    let lines = restored.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
    let lastListing = lines.lastIndex { $0.contains("Tests") }!
    check(lines[lastListing + 1] == "project" && lines[lastListing + 2] == "fixture>", "Fresh prompt follows ls without an unused-screen gap")
    check(!descendants(controller.content.view).compactMap { ($0 as? NSTextField)?.stringValue }.contains { $0 == "Saved output" || $0 == "Live zsh" }, "One terminal surface has no saved/live pane labels")
    do { try controller.terminal.restoreSnapshot(safe); check(false, "Restore must reject a running shell") }
    catch TerminalAdapter.RestoreError.shellAlreadyStarted { check(true, "Restoration cannot overwrite a running terminal") }

    controller.terminal.send("printf 'FRESH_VAR_%s\\n' \"${TRANSCRIPT_OLD_ONLY-unset}\"; printf 'FRESH_JOBS_%s\\n' \"$(jobs -p)\"\n")
    try await awaitCondition("New commands work without old variables or restarted jobs") {
        controller.terminal.displayText.contains("FRESH_VAR_unset") && controller.terminal.displayText.split(separator: "\n").contains { $0.trimmingCharacters(in: .whitespacesAndNewlines) == "FRESH_JOBS_" }
    }
    controller.terminal.terminalView.selectAll(nil)
    controller.terminal.terminalView.copy(NSNull())
    let combinedCopy = board.string(forType: .string) ?? ""
    check(combinedCopy.contains("README.md") && combinedCopy.contains("FRESH_VAR_unset"), "One selection copies saved and new output across their boundary")

    // A second restoration checks long/color/adversarial history alongside a fresh PTY.
    controller.stop()
    try await awaitCondition("First fresh shell is reaped") { controller.terminal.session.isShutdownComplete }
    let checksDefaultsName = "TranscriptChecks.\(UUID())"
    let checksDefaults = UserDefaults(suiteName: checksDefaultsName)!
    defer { checksDefaults.removePersistentDomain(forName: checksDefaultsName) }
    let checks = AppController(defaults: checksDefaults, storageRoot: popupStorageRoot)
    checks.start()
    let displayParser = OfflineSnapshotParser(cols: 500, rows: 8)
    displayParser.feed("\u{1b}[31mSaved error\u{1b}[0m\r\nUnicode: 界 café e\u{301} 🐈\r\ntouch '\(marker.path)'\r\nexport TRANSCRIPT_OLD_ONLY=secret\r\nping 127.0.0.1\r\ntraining epoch 49\r\n" + String(repeating: "wide-row-", count: 45))
    let extra = displayParser.capture()
    let display = RenderedSnapshot(rows: oldSnapshot.rows.prefix(oldSnapshot.continuationRow ?? oldSnapshot.rows.count)
        + colored.rows.prefix(4) + safe.rows.prefix(safe.continuationRow ?? safe.rows.count)
        + extra.rows.prefix(extra.continuationRow ?? extra.rows.count))
    checks.terminal.launchSession = {
        let dimensions = checks.terminal.dimensions
        try checks.terminal.session.start(environment: fixtureEnvironment, directory: temporary.path,
                                          cols: dimensions.cols, rows: dimensions.rows)
    }
    try checks.terminal.restoreSnapshot(display)
    checks.showPopup()
    try await awaitCondition("Colored history and fresh prompt are usable") { checks.popover.isShown && checks.terminal.session.activity == .idle }
    check(!FileManager.default.fileExists(atPath: marker.path), "Saved command lines never execute")
    check(checks.terminal.displayText.contains("Saved error") && checks.terminal.displayText.contains("readable after"), "Saved text is installed into the actual terminal buffer")
    checks.terminal.terminalView.selectAll(nil); checks.terminal.terminalView.copy(NSNull())
    check(board.string(forType: .string)?.contains("Unicode: 界 café e\u{301} 🐈") == true, "Unified terminal selection copies saved Unicode")
    check(board.string(forType: .string)?.contains(String(repeating: "wide-row-", count: 45)) == true, "Wide saved rows wrap without losing text")
    let oldDimensions = checks.terminal.dimensions
    checks.popover.contentSize = NSSize(width: checks.content.view.frame.width + 120, height: 560)
    try await awaitCondition("Resize updates live terminal columns") { checks.terminal.dimensions.cols != oldDimensions.cols }
    checks.terminal.terminalView.selectAll(nil); checks.terminal.terminalView.copy(NSNull())
    check(board.string(forType: .string)?.contains(String(repeating: "wide-row-", count: 45)) == true,
          "Normal resize reflow preserves wide saved text")
    let afterResize = checks.terminal.captureSnapshot()
    check(afterResize.rows.flatMap(\.runs).contains { $0.text.contains("ERROR") && $0.foreground == colored.rows[0].runs[0].foreground }, "Saved colors survive terminal reflow")
    checks.terminal.send("stty size; printf 'NEW_COMMAND_%s\\n' ok\n")
    let dimensions = checks.terminal.dimensions
    try await awaitCondition("PTY dimensions follow the resized unified terminal") { checks.terminal.displayText.contains("\(dimensions.rows) \(dimensions.cols)") && checks.terminal.displayText.contains("NEW_COMMAND_ok") }
    check(!FileManager.default.fileExists(atPath: marker.path), "New interaction never executes historical commands")
    check(!descendants(checks.content.view).compactMap { ($0 as? NSTextField)?.stringValue }.contains { $0.localizedCaseInsensitiveContains("truncat") || $0.contains("2,000") }, "Terminal UI shows no truncation notice")
    checks.stop()
    try await awaitCondition("Second fresh proof shell is reaped") { checks.terminal.session.isShutdownComplete }
    measureTranscript()

    if CommandLine.arguments.contains("--pause-for-visual-check") {
        // Leave the user a clean, realistic ls continuation rather than test diagnostics.
        let preview = AppController(defaults: checksDefaults, storageRoot: popupStorageRoot)
        preview.start()
        preview.terminal.launchSession = {
            let dimensions = preview.terminal.dimensions
            try preview.terminal.session.start(environment: userEnvironment, directory: NSHomeDirectory(),
                                               cols: dimensions.cols, rows: dimensions.rows)
        }
        try preview.terminal.restoreSnapshot(listingSnapshot)
        preview.showPopup()
        try await awaitCondition("Visual preview is ready for new input") { preview.popover.isShown && preview.terminal.session.activity == .idle }
        print("READY: Continuous terminal visual check"); fflush(stdout)
        try await Task.sleep(for: .seconds(30))
        preview.stop()
        try await awaitCondition("Preview shell is reaped") { preview.terminal.session.isShutdownComplete }
    }
    print("PASS: Transcript continuation fixtures complete")
}

@MainActor func residentBytes() -> UInt64 {
    var info = mach_task_basic_info()
    var size = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<integer_t>.size)
    let status = withUnsafeMutablePointer(to: &info) { pointer in
        pointer.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
            task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &size)
        }
    }
    return status == KERN_SUCCESS ? info.resident_size : 0
}

@MainActor func measureTranscript(counts: [Int] = [2_000, 20_000, 200_000]) {
    let color = RenderedSnapshot.RGB(red: 65535, green: 0, blue: 0)
    let background = RenderedSnapshot.RGB(red: 0, green: 0, blue: 0)
    // Exercise the bounded terminal parser as well as the output-only sequence converter.
    for count in counts {
        autoreleasepool {
            let before = residentBytes()
            let parser = OfflineSnapshotParser(cols: 80, rows: 24)
            let streamStarted = ContinuousClock.now
            for _ in 0..<count { parser.feed("streamed colored \u{1b}[31mresult\u{1b}[0m\r\n") }
            let streamTime = streamStarted.duration(to: .now)
            let started = ContinuousClock.now
            let snapshot = parser.capture()
            let captureTime = started.duration(to: .now)
            let restoreStarted = ContinuousClock.now
            let restored = OfflineSnapshotParser(cols: 80, rows: 24)
            let installed = snapshot.install(in: restored.view)
            check(snapshot.rows.count == 2_000 && snapshot.utf8Bytes == 160_000 && installed > 0 && installed <= 2_000, "Parser stream \(count) retains fixed rendered tail")
            print("PARSER_MEASURE rows=\(count) retainedRows=\(snapshot.rows.count) utf8=\(snapshot.utf8Bytes) installedRows=\(installed) rssBefore=\(before) rssRetained=\(residentBytes()) stream=\(streamTime) capture=\(captureTime) restore=\(restoreStarted.duration(to: .now))")
        }
    }
    for count in counts {
        autoreleasepool {
            let before = residentBytes()
            let started = ContinuousClock.now
            let rows = (0..<count).lazy.map { index in
                RenderedSnapshot.Row(runs: [.init(text: String(format: "stream-%08d", index), foreground: color, background: background)])
            }
            let snapshot = RenderedSnapshot(rows: rows)
            let captureTime = started.duration(to: .now)
            let restoreStarted = ContinuousClock.now
            let restored = OfflineSnapshotParser(cols: 80, rows: 24)
            let installed = snapshot.install(in: restored.view)
            let restoreTime = restoreStarted.duration(to: .now)
            check(snapshot.rows.count == 2_000 && snapshot.utf8Bytes == 30_000, "Stream \(count) retains fixed 2,000-row / 30,000-byte tail")
            check(snapshot.rows.first?.text == String(format: "stream-%08d", count - 2_000), "Stream \(count) retains newest rows")
            print("MEASURE rows=\(count) retainedRows=\(snapshot.rows.count) utf8=\(snapshot.utf8Bytes) installedRows=\(installed) rssBefore=\(before) rssRetained=\(residentBytes()) capture=\(captureTime) restore=\(restoreTime)")
        }
    }
}
