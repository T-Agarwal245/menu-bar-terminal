import Foundation

/// Cursor counts Unicode scalars, matching zsh's multibyte CURSOR indexing.
public struct EditableDraft: Codable, Equatable, Sendable {
    public let text: String
    public let cursor: Int
    public init(text: String, cursor: Int) {
        self.text = text; self.cursor = cursor
    }
    public var isValid: Bool {
        !text.contains("\0") && (0...text.unicodeScalars.count).contains(cursor)
    }
}
