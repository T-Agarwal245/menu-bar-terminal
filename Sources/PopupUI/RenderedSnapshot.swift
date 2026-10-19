import AppKit
import SwiftTerm

/// Output-only boundary: no terminal controls, shell identity, jobs or environment.
public struct RenderedSnapshot: Equatable, Sendable, Codable {
    public static let rowLimit = 2_000
    public struct RGB: Equatable, Sendable, Codable {
        public let red, green, blue: UInt16
        public init(red: UInt16, green: UInt16, blue: UInt16) {
            self.red = red; self.green = green; self.blue = blue
        }
        init(_ color: NSColor) {
            let color = color.usingColorSpace(.sRGB)!
            red = UInt16((min(1, max(0, color.redComponent)) * 65535).rounded())
            green = UInt16((min(1, max(0, color.greenComponent)) * 65535).rounded())
            blue = UInt16((min(1, max(0, color.blueComponent)) * 65535).rounded())
        }
        var native: NSColor { NSColor(srgbRed: Double(red) / 65535, green: Double(green) / 65535,
                                     blue: Double(blue) / 65535, alpha: 1) }
    }
    public struct Run: Equatable, Sendable, Codable {
        public let text: String
        public let foreground, background: RGB
        public init(text: String, foreground: RGB, background: RGB) {
            // A row cannot inject line boundaries or text-view controls.
            self.text = String(text.map { character in
                character.unicodeScalars.contains { $0.value < 32 || (0x7f...0x9f).contains($0.value)
                    || $0.value == 0x2028 || $0.value == 0x2029 } ? " " : character
            })
            self.foreground = foreground; self.background = background
        }
    }
    public struct Row: Equatable, Sendable, Codable {
        public let runs: [Run]
        public let usedColumns: Int?
        public let isWrapped: Bool
        public init(runs: [Run], usedColumns: Int? = nil, isWrapped: Bool = false) {
            self.runs = runs; self.usedColumns = usedColumns; self.isWrapped = isWrapped
        }
        public var text: String { runs.map(\.text).joined() }
    }
    public let rows: [Row]
    /// Number of captured rows preceding the fresh prompt. Trailing unused screen
    /// rows and the previous idle prompt are not installed into the fresh display.
    public private(set) var continuationRow: Int?
    /// Consumes streams without retaining their prefix. This cap includes screen rows.
    public init<S: Sequence>(rows: S) where S.Element == Row {
        var ring: [Row] = []; ring.reserveCapacity(Self.rowLimit)
        var next = 0
        for row in rows {
            if ring.count < Self.rowLimit { ring.append(row) }
            else { ring[next] = row; next = (next + 1) % Self.rowLimit }
        }
        self.rows = next == 0 ? ring : Array(ring[next...] + ring[..<next])
    }
    public var text: String { rows.map(\.text).joined(separator: "\n") }
    public var utf8Bytes: Int { rows.reduce(0) { $0 + $1.runs.reduce(0) { $0 + $1.text.utf8.count } } }

    @MainActor public static func capture(_ view: TerminalView, atIdlePrompt: Bool = false) -> Self {
        let terminal = view.terminal!
        view.prepareRenderedSnapshot()
        let count = terminal.renderedSnapshotRowCount
        var rows: [Row] = []; rows.reserveCapacity(min(count, rowLimit))
        // A snapshot sees one fixed palette. Adjacent cells commonly share an
        // attribute, so avoid repeating AppKit color resolution for every column.
        var resolvedAttribute: Attribute?
        var resolvedPair: (RGB, RGB)?
        for index in max(0, count - rowLimit)..<count {
            guard let line = terminal.bufferLine(atRow: index) else { continue }
            var runs: [Run] = []
            var text = ""
            var previous: (RGB, RGB)?
            for col in 0..<line.count {
                let cell = line[col]
                // Wide-character continuation cells occupy columns, not extra text.
                if cell.width == 0 { continue }
                let pair: (RGB, RGB)
                if resolvedAttribute == cell.attribute, let cached = resolvedPair {
                    pair = cached
                } else {
                    let colors = view.renderedSnapshotColors(for: cell.attribute)
                    pair = (RGB(colors.foreground), RGB(colors.background))
                    resolvedAttribute = cell.attribute; resolvedPair = pair
                }
                if let previous, previous.0 != pair.0 || previous.1 != pair.1 {
                    runs.append(Run(text: text, foreground: previous.0, background: previous.1)); text = ""
                }
                previous = pair
                text.append(cell.attribute.style.contains(.invisible) ? " " : terminal.getCharacter(for: cell))
            }
            if let previous { runs.append(Run(text: text, foreground: previous.0, background: previous.1)) }
            var used = min(line.count, line.getTrimmedLength())
            // Retain explicit painted background cells even when their code is null.
            for col in (used..<line.count).reversed() {
                if (line[col].attribute.bg != .defaultInvertedColor && line[col].attribute.bg != .defaultColor) || line[col].attribute.style.contains(.inverse) {
                    used = col + 1; break
                }
            }
            rows.append(Row(runs: runs, usedColumns: used, isWrapped: line.isWrapped))
        }
        var result = Self(rows: rows)
        let origin = atIdlePrompt ? terminal.activeSemanticPromptOrigin?.row : nil
        let start = max(0, count - rowLimit)
        let lastContent = rows.lastIndex { ($0.usedColumns ?? 0) > 0 }.map { start + $0 + 1 } ?? start
        let boundary = origin ?? max(lastContent, terminal.renderedSnapshotCursorRow + (terminal.buffer.x > 0 ? 1 : 0))
        result.continuationRow = max(0, min(result.rows.count, boundary - max(0, count - rowLimit)))
        return result
    }

    public func encoded() throws -> Data {
        try JSONEncoder().encode(Envelope(version: 1, snapshot: self))
    }
    public static func decode(_ data: Data) throws -> Self {
        let envelope = try JSONDecoder().decode(Envelope.self, from: data)
        let value = envelope.snapshot
        guard envelope.version == 1, value.rows.count <= rowLimit,
              value.continuationRow.map({ (0...value.rows.count).contains($0) }) ?? true,
              value.rows.allSatisfy({ $0.usedColumns.map { $0 >= 0 } ?? true }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        // Reapply the output-only text boundary rather than trusting decoded strings.
        var clean = Self(rows: value.rows.map { row in
            Row(runs: row.runs.map { Run(text: $0.text, foreground: $0.foreground, background: $0.background) },
                usedColumns: row.usedColumns, isWrapped: row.isWrapped)
        })
        clean.continuationRow = value.continuationRow
        return clean
    }
    private struct Envelope: Codable { let version: Int; let snapshot: RenderedSnapshot }
    public var retainedText: String {
        var result = ""
        for (index, row) in rows.prefix(continuationRow ?? rows.count).enumerated() {
            if index > 0 && !row.isWrapped { result += "\n" }
            var line = row.text
            while line.last == " " { line.removeLast() }
            result += line
        }
        return result
    }

    /// Direct data-cell installation; no stored bytes enter the escape parser.
    @MainActor @discardableResult public func install(in view: TerminalView) -> Int {
        let visibleRows = rows.prefix(continuationRow ?? rows.count)
        let transferred = visibleRows.map { row in
            Terminal.SnapshotRow(runs: row.runs.map { run in
                Terminal.SnapshotRun(text: run.text,
                    foreground: Color(red: run.foreground.red, green: run.foreground.green, blue: run.foreground.blue),
                    background: Color(red: run.background.red, green: run.background.green, blue: run.background.blue))
            }, usedColumns: row.usedColumns, isWrapped: row.isWrapped)
        }
        let installed = view.terminal.installRenderedSnapshot(transferred)
        view.selectNone()
        view.feed(byteArray: [UInt8]()[...])
        view.scrollTo(row: view.terminal.buffer.yDisp)
        return installed
    }

}

/// Used only for legacy/adversarial fixtures. No PTY, clipboard, URL opener or live adapter.
@MainActor public final class OfflineSnapshotParser: NSObject, @preconcurrency TerminalDelegate {
    public let view: TerminalView
    public private(set) var deniedReplies = 0
    public private(set) var deniedClipboardReads = 0
    public private(set) var deniedClipboardWrites = 0
    public private(set) var deniedExternalRequests = 0
    public init(cols: Int = 80, rows: Int = 24) {
        let options = TerminalOptions(cols: cols, rows: rows, scrollback: RenderedSnapshot.rowLimit,
                                      enableSixelReported: false, kittyImageCacheLimitBytes: 0)
        view = TerminalView(frame: NSRect(x: 0, y: 0, width: 720, height: 400), options: options)
        super.init()
        view.terminal = Terminal(delegate: self, options: options)
    }
    public func feed(_ text: String) { view.terminal.feed(text: text) }
    public func capture() -> RenderedSnapshot { .capture(view) }
    public func colorChanged(source: Terminal, idx: Int?) { view.colorChanged(source: source, idx: idx) }
    public func setForegroundColor(source: Terminal, color: Color) {
        source.foregroundColor = color; view.setForegroundColor(source: source, color: color)
    }
    public func setBackgroundColor(source: Terminal, color: Color) {
        source.backgroundColor = color; view.setBackgroundColor(source: source, color: color)
    }
    public func send(source: Terminal, data: ArraySlice<UInt8>) { deniedReplies += 1 }
    public func clipboardRead(source: Terminal) -> Data? { deniedClipboardReads += 1; return nil }
    public func clipboardCopy(source: Terminal, content: Data) { deniedClipboardWrites += 1 }
    public func isProcessTrusted(source: Terminal) -> Bool { false }
    public func iTermContent(source: Terminal, content: ArraySlice<UInt8>) { deniedExternalRequests += 1 }
    public func notify(source: Terminal, title: String, body: String) { deniedExternalRequests += 1 }
    public func windowCommand(source: Terminal, command: Terminal.WindowManipulationCommand) -> [UInt8]? {
        deniedExternalRequests += 1; return nil
    }
    public func createImage(source: Terminal, data: Data, width: ImageSizeRequest, height: ImageSizeRequest, preserveAspectRatio: Bool) { deniedExternalRequests += 1 }
    public func createImageFromBitmap(source: Terminal, bytes: inout [UInt8], width: Int, height: Int) { deniedExternalRequests += 1 }
}
