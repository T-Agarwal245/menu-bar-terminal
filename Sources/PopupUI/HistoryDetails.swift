import AppKit
import TerminalCore

extension PopupViewController {
    func setupDetails() {
        detailsContainer.translatesAutoresizingMaskIntoConstraints = false
        terminalContainer.addSubview(detailsContainer)
        NSLayoutConstraint.activate([
            detailsContainer.leadingAnchor.constraint(equalTo:terminalContainer.leadingAnchor),
            detailsContainer.trailingAnchor.constraint(equalTo:terminalContainer.trailingAnchor),
            detailsContainer.topAnchor.constraint(equalTo:terminalContainer.topAnchor),
            detailsContainer.bottomAnchor.constraint(equalTo:terminalContainer.bottomAnchor)
        ])
        // Same layout as the terminal: a bar of quiet actions, a header, then
        // the retained output edge to edge on the text background.
        let back = NSButton(title:"Back",target:self,action:#selector(backFromDetails))
        back.identifier = NSUserInterfaceItemIdentifier("details-back")
        PopupStyle.textAction(back, symbol:"chevron.left")
        back.toolTip = "Back to History"
        let copy = NSButton(title:"Copy all",target:self,action:#selector(copyDetails))
        copy.identifier = NSUserInterfaceItemIdentifier("details-copy-all")
        PopupStyle.toolbarButton(copy, symbol:"doc.on.doc", tip:"Copy all output")
        let export = NSButton(title:"Export text…",target:self,action:#selector(exportDetails))
        export.identifier = NSUserInterfaceItemIdentifier("details-export")
        PopupStyle.toolbarButton(export, symbol:"square.and.arrow.up", tip:"Export output as text")
        let reopen = NSButton(title:"Reopen",target:self,action:#selector(reopenDetails))
        reopen.identifier = NSUserInterfaceItemIdentifier("details-reopen")
        reopen.bezelStyle = .rounded; reopen.controlSize = .small
        reopen.font = .systemFont(ofSize:NSFont.smallSystemFontSize)
        reopen.image = PopupStyle.symbol("arrow.uturn.left", "Reopen", size:10, weight:.semibold)
        reopen.imagePosition = .imageLeading; reopen.imageHugsTitle = true
        reopen.toolTip = "Reopen this session in the terminal"
        reopen.setContentHuggingPriority(.required, for:.horizontal)
        let spacer = NSView(); spacer.setContentHuggingPriority(.defaultLow, for:.horizontal)
        let actions = NSStackView(views:[back,spacer,copy,export,reopen])
        actions.spacing = 4; actions.alignment = .centerY
        actions.edgeInsets = NSEdgeInsets(top:8,left:8,bottom:4,right:12)
        detailsMetadata.isEditable = false; detailsMetadata.isSelectable = true
        detailsMetadata.drawsBackground = false
        detailsMetadata.textContainerInset = NSSize(width:12,height:2)
        detailsMetadata.isVerticallyResizable = false; detailsMetadata.isHorizontallyResizable = false
        detailsMetadata.textContainer?.widthTracksTextView = true
        detailsMetadata.font = .systemFont(ofSize:12)
        detailsMetadata.setAccessibilityLabel("Archive metadata and retention")
        detailsMetadata.translatesAutoresizingMaskIntoConstraints = false
        detailsMetadata.heightAnchor.constraint(equalToConstant:58).isActive = true
        let divider = NSBox(); divider.boxType = .separator
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true
        scroll.borderType = .noBorder; scroll.drawsBackground = true
        scroll.backgroundColor = .textBackgroundColor
        detailsText.isEditable = false; detailsText.isSelectable = true
        detailsText.drawsBackground = true; detailsText.backgroundColor = .textBackgroundColor
        detailsText.textContainerInset = NSSize(width:8,height:8)
        detailsText.autoresizingMask = [.width]; detailsText.isVerticallyResizable = true
        detailsText.textContainer?.widthTracksTextView = true
        detailsText.setAccessibilityLabel("Retained archive output")
        scroll.documentView = detailsText
        let stack = NSStackView(views:[actions,detailsMetadata,divider,scroll])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 4
        stack.setCustomSpacing(8, after:detailsMetadata); stack.setCustomSpacing(0, after:divider)
        stack.translatesAutoresizingMaskIntoConstraints = false
        detailsContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo:detailsContainer.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo:detailsContainer.trailingAnchor),
            stack.topAnchor.constraint(equalTo:detailsContainer.topAnchor),
            stack.bottomAnchor.constraint(equalTo:detailsContainer.bottomAnchor),
            actions.widthAnchor.constraint(equalTo:stack.widthAnchor),
            detailsMetadata.widthAnchor.constraint(equalTo:stack.widthAnchor),
            divider.widthAnchor.constraint(equalTo:stack.widthAnchor),
            scroll.widthAnchor.constraint(equalTo:stack.widthAnchor),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant:70)
        ])
        detailsContainer.isHidden = true
    }
    public func controlTextDidChange(_ notification: Notification) { historyScroll.contentView.scroll(to:.zero); onSearch?(historyQuery) }
    public func setSearchQuery(_ value: String) { _ = view; searchField.stringValue = value; onSearch?(value) }
    func loadMoreIfNeeded() {
        guard isShowingHistory, !isShowingDetails, hasMoreHistory,
              historyScroll.contentView.bounds.maxY >= historyRows.bounds.height-120 else { return }
        onMoreHistory?()
    }
    public func updateSearchPage(_ page: HistoryPage, append: Bool, recentlyDeleted: [SavedSession]? = nil) {
        let point = historyScroll.contentView.bounds.origin
        let anchor = historyRows.arrangedSubviews.first { $0.identifier?.rawValue.hasPrefix("archive-row-") == true && $0.frame.maxY > point.y }
        let anchorID = anchor?.identifier
        let anchorOffset = anchor.map { point.y-$0.frame.minY } ?? 0
        if !append { searchResults.removeAll() }
        for result in page.results { searchResults[result.session.id] = result.snippet }
        hasMoreHistory = page.hasMore
        let items = append ? historyItems + page.results.map(\.session) : page.results.map(\.session)
        updateHistory(items,recentlyDeleted:recentlyDeleted ?? recentlyDeletedItems)
        view.layoutSubtreeIfNeeded()
        let restored = historyRows.arrangedSubviews.first { $0.identifier == anchorID && anchorID != nil }
        historyScroll.contentView.scroll(to: restored.map { NSPoint(x:point.x,y:max(0,$0.frame.minY+anchorOffset)) } ?? point)
        historyScroll.reflectScrolledClipView(historyScroll.contentView)
    }
    @objc func inspectItem(_ sender: NSButton) { if let id = detailButtons[sender] { onDetails?(id) } }
    public func showDetails(_ value: SavedSession, snapshot: RenderedSnapshot) {
        _ = view
        historyScrollPoint = historyScroll.contentView.bounds.origin
        let anchor = historyRows.arrangedSubviews.first { $0.identifier?.rawValue.hasPrefix("archive-row-") == true && $0.frame.maxY > historyScrollPoint.y }
        detailsHistoryAnchor = anchor?.identifier
        detailsHistoryOffset = anchor.map { historyScrollPoint.y-$0.frame.minY } ?? 0
        detailsID = value.id; detailsSnapshot = snapshot; detailsMetadataValue = value
        isShowingDetails = true
        historyScroll.isHidden = true; searchField.isHidden = true; detailsContainer.isHidden = false
        updateDetailsCountdown()
        view.window?.makeFirstResponder(detailsText)
        detailsText.textStorage?.setAttributedString(snapshot.attributedText)
        detailsText.frame.size = NSSize(width: max(100,terminalContainer.bounds.width),height:100)
        detailsText.sizeToFit()
        detailsText.scrollToBeginningOfDocument(nil)
    }
    public func updateDetailsCountdown(now: Date = Date()) {
        guard let value = detailsMetadataValue else { return }
        let retention: String
        if value.starred { retention = "Kept indefinitely" }
        else if let deadline = value.expiry {
            let seconds = max(0,Int(deadline.timeIntervalSince(now)))
            retention = seconds == 0 ? "Expires when you leave Details" : "Expires in \(seconds/3600)h \((seconds%3600)/60)m \(seconds%60)s"
        } else { retention = "No expiry deadline" }
        let selection = detailsMetadata.selectedRange(), scroll = detailsMetadata.visibleRect.origin
        let secondary: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize:11), .foregroundColor: NSColor.secondaryLabelColor]
        let text = NSMutableAttributedString(string:(value.title.isEmpty ? "Saved session" : value.title) + "\n",
            attributes:[.font: NSFont.monospacedSystemFont(ofSize:13, weight:.semibold), .foregroundColor: NSColor.labelColor,
                        .paragraphStyle: { let p = NSMutableParagraphStyle(); p.paragraphSpacing = 3; p.lineBreakMode = .byTruncatingTail; return p }()])
        text.append(NSAttributedString(string:"\(value.directory) · \(value.updated.formatted(date:.abbreviated, time:.shortened))\n", attributes:secondary))
        text.append(NSAttributedString(string:(value.starred ? "★ " : "") + retention, attributes:secondary.merging([
            .foregroundColor: value.starred ? NSColor.systemYellow : NSColor.secondaryLabelColor]) { $1 }))
        detailsMetadata.textStorage?.setAttributedString(text)
        let count = detailsMetadata.string.utf16.count, location = min(selection.location,detailsMetadata.string.utf16.count)
        detailsMetadata.setSelectedRange(NSRange(location:location,length:min(selection.length,count-location)))
        detailsMetadata.scroll(scroll)
    }
    public func leaveDetails() {
        guard isShowingDetails else { return }
        isShowingDetails = false; detailsID = nil; detailsSnapshot = nil; detailsMetadataValue = nil
        detailsContainer.isHidden = true; detailsText.textStorage?.setAttributedString(NSAttributedString(string:""))
        historyScroll.isHidden = !isShowingHistory; searchField.isHidden = !isShowingHistory
        view.layoutSubtreeIfNeeded()
        let anchor = historyRows.arrangedSubviews.first { $0.identifier == detailsHistoryAnchor && detailsHistoryAnchor != nil }
        historyScroll.contentView.scroll(to: anchor.map { NSPoint(x:historyScrollPoint.x,y:max(0,$0.frame.minY+detailsHistoryOffset)) } ?? historyScrollPoint)
        view.window?.makeFirstResponder(searchField)
        onLeaveDetails?()
    }
    @objc func backFromDetails() { leaveDetails() }
    @objc func reopenDetails() { if let detailsID { onSelectArchive?(detailsID) } }
    @objc func copyDetails() { if let detailsSnapshot { copyText(detailsSnapshot.retainedText) } }
    @objc func exportDetails() { if let detailsSnapshot { exportText(detailsSnapshot.retainedText) } }
    @objc func copyLiveOutput() { if let terminal { copyText(terminal.captureExportSnapshot().retainedText) } }
    @objc func exportLiveOutput() {
        // Capture before presenting the save panel; this immutable value excludes later output.
        if let terminal { exportText(terminal.captureExportSnapshot().retainedText) }
    }
    private func copyText(_ text: String) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text,forType:.string) }
    private func exportText(_ text: String) {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "terminal-output.txt"
        panel.canCreateDirectories = true
        isExporting = true; onExportTracking?(true)
        let completion: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            defer { self?.isExporting = false; self?.onExportTracking?(false) }
            guard response == .OK, let url = panel.url else { return }
            Task {
                do { try await OutputExport.write(text,to:url) }
                catch { self?.showSessionError("Could not export output: " + error.localizedDescription) }
            }
        }
        if let window = view.window { panel.beginSheetModal(for:window,completionHandler:completion) }
        else { panel.begin(completionHandler:completion) }
    }
}

extension RenderedSnapshot {
    @MainActor var attributedText: NSAttributedString {
        let value = NSMutableAttributedString(string:"")
        let shown = rows.prefix(continuationRow ?? rows.count)
        // The terminal's default colours were baked in when the archive was
        // captured. Show them as the current text colours instead, so an
        // archive saved in dark mode still reads naturally in light mode.
        var weight: [RGB: Int] = [:]
        for row in shown { for run in row.runs { weight[run.background, default:0] += run.text.count } }
        let plainBackground = weight.max { $0.value < $1.value }?.key
        // Grey text on the plain background is ordinary output; colours are kept.
        func isPlain(_ color: RGB) -> Bool {
            let values = [color.red, color.green, color.blue].map { Double($0) / 65535 }
            return values.max()! - values.min()! < 0.08
        }
        for (index,row) in shown.enumerated() {
            if index > 0 && !row.isWrapped { value.append(NSAttributedString(string:"\n")) }
            // Presentation preserves colors without ever feeding historical bytes to a parser.
            var remaining = row.text
            while remaining.last == " " { remaining.removeLast() }
            var available = remaining.count
            for run in row.runs {
                let text = String(run.text.prefix(available)); available -= text.count
                var attributes: [NSAttributedString.Key: Any] = [.font:NSFont.monospacedSystemFont(ofSize:12,weight:.regular),
                    .foregroundColor: run.background == plainBackground && isPlain(run.foreground) ? NSColor.textColor : run.foreground.native]
                if run.background != plainBackground { attributes[.backgroundColor] = run.background.native }
                value.append(NSAttributedString(string:text, attributes:attributes))
            }
        }
        return value
    }
}
