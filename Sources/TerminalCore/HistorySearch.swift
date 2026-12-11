import Foundation

public struct SearchSnippet: Sendable, Equatable {
    public let text: String
    /// UTF-16 ranges in the original displayed text.
    public let highlights: [NSRange]
}
public struct HistoryResult: Sendable {
    public let session: SavedSession
    public let snippet: SearchSnippet?
    public init(session: SavedSession, snippet: SearchSnippet?) { self.session = session; self.snippet = snippet }
}
public struct HistoryPage: Sendable {
    public let results: [HistoryResult]
    public let hasMore: Bool
    public init(results: [HistoryResult], hasMore: Bool) { self.results = results; self.hasMore = hasMore }
}

/// One matcher supplies dictionary scoring and original-text highlight ranges.
public enum HistorySearch {
    struct Token { let word: String; let range: NSRange }
    struct Match { let kind: Int; let quality: Int; let positions: [Int] }
    private static let tokenRegex = try! NSRegularExpression(pattern: "\\S+")
    static func normalize(_ text: String) -> String { text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")) }
    static func tokens(_ text: String) -> [Token] {
        // Keep terminal flags, paths, and identifiers intact; whitespace separates terms.
        let ns = text as NSString
        return tokenRegex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map {
            Token(word: normalize(ns.substring(with: $0.range)), range: $0.range)
        }
    }
    static func match(_ query: String, _ word: String) -> Match? {
        let q = Array(query), w = Array(word)
        guard !q.isEmpty else { return nil }
        if query == word { return Match(kind: 0, quality: 100, positions: Array(w.indices)) }
        if word.hasPrefix(query) { return Match(kind: 1, quality: 100 - min(50, w.count-q.count), positions: Array(q.indices)) }
        guard q.count > 2 else { return nil }
        // Substrings preserve useful matching inside paths and punctuation.
        if let range = word.range(of: query) {
            let start = word.distance(from: word.startIndex, to: range.lowerBound)
            return Match(kind: 1, quality: 40, positions: Array(start..<start+q.count))
        }
        guard q.count > 2 else { return nil }
        var positions: [Int] = [], next = 0
        for c in q {
            guard let index = w.indices.dropFirst(next).first(where: { w[$0] == c }) else { positions = []; break }
            positions.append(index); next = index + 1
        }
        if let first = positions.first, let last = positions.last {
            let gaps = last-first+1-q.count
            if gaps <= max(4, q.count*2) {
                return Match(kind: 2, quality: 100 - gaps*5 - min(30, first), positions: positions)
            }
        }
        let allowance = q.count >= 7 ? 2 : 1
        guard abs(q.count-w.count) <= allowance else { return nil }
        var previous = Array(0...w.count), beforePrevious = previous
        for i in 1...q.count {
            var row = [i] + Array(repeating: 0, count: w.count)
            if !w.isEmpty { for j in 1...w.count {
                row[j] = min(row[j-1]+1, previous[j]+1, previous[j-1]+(q[i-1] == w[j-1] ? 0 : 1))
                if i > 1 && j > 1 && q[i-1] == w[j-2] && q[i-2] == w[j-1] {
                    row[j] = min(row[j], beforePrevious[j-2]+1)
                }
            } }
            beforePrevious = previous; previous = row
        }
        guard previous[w.count] <= allowance else { return nil }
        return Match(kind: 3, quality: 100-previous[w.count]*20, positions: Array(w.indices))
    }
    static func snippet(query: String, text: String) -> SearchSnippet? {
        let queries = tokens(query).map(\.word), words = tokens(text)
        var matches: [(NSRange, Int)] = []
        var cache: [String: [Match]] = [:]
        for token in words {
            let hits: [Match]
            if let cached = cache[token.word] { hits = cached }
            else { hits = queries.compactMap { match($0,token.word) }; cache[token.word] = hits }
            for hit in hits {
                // Map folded characters back to original graphemes, including expansions.
                let original = (text as NSString).substring(with: token.range)
                var mapping: [NSRange] = [], offset = token.range.location
                for c in original {
                    let length = String(c).utf16.count
                    for _ in normalize(String(c)) { mapping.append(NSRange(location: offset, length: length)) }
                    offset += length
                }
                for position in hit.positions where position < mapping.count { matches.append((mapping[position], hit.kind)) }
            }
        }
        guard let best = matches.min(by: { $0.1 == $1.1 ? $0.0.location < $1.0.location : $0.1 < $1.1 }) else { return nil }
        let ns = text as NSString
        let start = max(0, best.0.location-40), end = min(ns.length, start+180)
        let range = ns.rangeOfComposedCharacterSequences(for: NSRange(location: start, length: end-start))
        let prefix = range.location > 0 ? "…" : ""
        let displayed = prefix + ns.substring(with: range).replacingOccurrences(of: "\n", with: " ") + (NSMaxRange(range) < ns.length ? "…" : "")
        let highlights = Set(matches.compactMap { match -> NSRange? in
            guard match.0.location >= range.location, NSMaxRange(match.0) <= NSMaxRange(range) else { return nil }
            return NSRange(location: match.0.location-range.location+prefix.utf16.count, length: match.0.length)
        })
        return SearchSnippet(text: displayed, highlights: highlights.sorted { $0.location < $1.location })
    }
}
