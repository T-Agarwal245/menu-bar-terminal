import Foundation

public struct PromptContext: Equatable, Sendable {
    /// The cursor's line up to the cursor, and the line directly above it.
    public let cursorLine, previousLine: String
    public init(cursorLine: String, previousLine: String) {
        self.cursorLine = cursorLine; self.previousLine = previousLine
    }
}

/// How the foreground program reads the terminal.
enum PromptInputMode { case line, hiddenLine, keys }

/// Programs do not announce that they are waiting, so this judges the text left on
/// screen once output has gone quiet. Ambiguous text is treated as ordinary work.
enum PromptDetector {
    private static let options: NSString.CompareOptions = [.regularExpression, .caseInsensitive]
    /// "[y/N]", "(yes/no)", "[Y/n/q]", "press any key", "press RETURN to continue".
    private static let choice = #"[\[(]\s*(y|yes)\s*/\s*[^\])]*[\])]\s*[?:>]*$|\b(press|hit)\b.*\b(any key|enter|return|to (continue|proceed|abort))\b"#
    private static let secret = #"\b(password|passphrase|passcode|pin|token|secret|code)\b"#
    private static let field = #"\b(password|passphrase|passcode|pin|token|secret|code|otp|username|user name|login|email|name|enter|choose|choice|select|selection|answer|continue|proceed|overwrite|replace)\b.*[:>]$"#

    /// Ignores the input mode, which a program may change just after printing.
    /// Runs on every read of output, so ordinary lines are rejected before any regex.
    static func mayBePrompt(_ context: PromptContext) -> Bool {
        let line = context.cursorLine.contains { $0 != " " } ? context.cursorLine : context.previousLine
        guard let last = line.last(where: { $0 != " " }) else { return false }
        if !"?:>])".contains(last) {
            let text = line.lowercased()
            guard ["press", "hit ", "pass"].contains(where: text.contains) || line.hasPrefix("? ") else { return false }
        }
        return [.hiddenLine, .line, .keys].contains { prompt(in: context, mode: $0) != nil }
    }

    static func prompt(in context: PromptContext, mode: PromptInputMode) -> String? {
        let line = context.cursorLine.trimmingCharacters(in: .whitespaces)
        // Some tools, including Homebrew, end the question with a newline.
        guard !line.isEmpty else {
            let above = context.previousLine.trimmingCharacters(in: .whitespaces)
            return matches(above, choice) || (mode == .hiddenLine && matches(above, secret + ".*:$")) ? context.previousLine : nil
        }
        let found = switch mode {
        case .hiddenLine: matches(line, #"[:?>]$"#) || matches(line, secret) || matches(line, choice)
        case .line: line.hasSuffix("?") || matches(line, choice) || matches(line, field)
        case .keys: line.hasPrefix("? ") || matches(line, choice) || matches(line, field)
        }
        return found ? line : nil
    }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: options) != nil
    }
}
