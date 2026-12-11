import Foundation

/// File I/O cannot stall the main actor's PTY drain while a command is running.
public enum OutputExport {
    public static func write(_ text: String, to url: URL) async throws {
        try await Task.detached(priority: .userInitiated) {
            try text.write(to: url, atomically: true, encoding: .utf8)
        }.value
    }
}
