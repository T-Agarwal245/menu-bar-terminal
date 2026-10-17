// Local read-only snapshot access; see PROVENANCE.md.
#if os(macOS)
import AppKit

extension Terminal {
    /// Includes scrollback and the active screen, independently of viewport scrolling.
    public var renderedSnapshotRowCount: Int { buffer.lines.count }
    public var renderedSnapshotCursorRow: Int { buffer.yBase + buffer.y }

    public struct SnapshotRun {
        public let text: String
        public let foreground, background: Color
        public init(text: String, foreground: Color, background: Color) {
            self.text = text; self.foreground = foreground; self.background = background
        }
    }
    public struct SnapshotRow {
        public let runs: [SnapshotRun]
        public let usedColumns: Int?
        public let isWrapped: Bool
        public init(runs: [SnapshotRun], usedColumns: Int?, isWrapped: Bool) {
            self.runs = runs; self.usedColumns = usedColumns; self.isWrapped = isWrapped
        }
    }

    /// Installs data cells into a fresh normal display, never feeding the parser or
    /// transport. The caller must do this before launching the fresh shell.
    @discardableResult public func installRenderedSnapshot(_ saved: [SnapshotRow]) -> Int {
        precondition(!isCurrentBufferAlternate)
        buffer.clear()
        let limit = min(2_000, max(0, buffer.lines.maxLength - 1))
        func append(_ line: BufferLine) {
            if buffer.lines.count == limit { buffer.lines.trimStart(count: 1) }
            if limit > 0 { buffer.lines.push(line) }
        }
        var line = buffer.getBlankLine(attribute: CharData.defaultAttr)
        var column = 0
        var first = true
        for row in saved.suffix(2_000) {
            if !first && !row.isWrapped {
                append(line)
                line = buffer.getBlankLine(attribute: CharData.defaultAttr)
                column = 0
            }
            first = false
            var consumed = 0
            for run in row.runs {
                let fg = Attribute.Color.snapshotRGB(red: run.foreground.red, green: run.foreground.green, blue: run.foreground.blue)
                let bg = Attribute.Color.snapshotRGB(red: run.background.red, green: run.background.green, blue: run.background.blue)
                let attribute = Attribute(fg: fg, bg: bg, style: .none)
                for character in run.text {
                    if let used = row.usedColumns, consumed >= used { break }
                    guard !character.unicodeScalars.contains(where: {
                        $0.value < 32 || (0x7f...0x9f).contains($0.value) || $0.value == 0x2028 || $0.value == 0x2029
                    }) else { continue }
                    let width = max(1, min(2, character.unicodeScalars.map { UnicodeUtil.columnWidth(rune: $0) }.max() ?? 1))
                    if column + width > cols {
                        append(line)
                        line = buffer.getBlankLine(attribute: CharData.defaultAttr)
                        line.isWrapped = true
                        column = 0
                    }
                    line[column] = makeCharData(attribute: attribute, char: character, size: Int8(width))
                    if width == 2 { line[column + 1] = makeCharData(attribute: attribute, code: 0, size: 0) }
                    column += width
                    consumed += width
                }
            }
        }
        if !first { append(line) }
        let installed = buffer.lines.count
        // Place the fresh prompt directly after saved content, with no padding gap.
        buffer.lines.push(buffer.getBlankLine(attribute: CharData.defaultAttr))
        while buffer.lines.count < rows { buffer.lines.push(buffer.getBlankLine(attribute: CharData.defaultAttr)) }
        buffer.yBase = max(0, installed + 1 - rows)
        buffer.yDisp = buffer.yBase
        buffer.y = installed - buffer.yBase
        buffer.x = 0
        refresh(startRow: 0, endRow: rows - 1)
        return installed
    }

}

extension TerminalView {
    /// Refresh deferred display colors without assigning terminal properties (which can
    /// rebuild its custom palette). Capture is independent of attachment/viewport state.
    public func prepareRenderedSnapshot() {
        _nativeFg = NSColor.make(color: terminal.foregroundColor)
        _nativeBg = NSColor.make(color: terminal.backgroundColor)
        colorChanged(source: terminal, idx: nil)
    }

    /// Uses the same palette, defaults, inverse, bold-bright and dim mapping as rendering.
    /// Returns values only; no parser input, protocol replies or external effects.
    public func renderedSnapshotColors(for attribute: Attribute) -> (foreground: NSColor, background: NSColor) {
        let resolved = getAttributes(attribute, withUrl: false)!
        return (resolved[.foregroundColor] as! NSColor, resolved[.backgroundColor] as! NSColor)
    }
}
#endif
