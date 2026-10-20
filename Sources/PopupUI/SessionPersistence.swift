import Foundation
import TerminalCore

private actor StoreWorker {
    let root: URL
    private var store: TranscriptStore?
    var failure: TranscriptStore.FailurePoint?
    private var writesBeforeFailure = 0
    init(root: URL) { self.root = root }
    func setFailure(_ failure: TranscriptStore.FailurePoint?, afterWrites: Int) {
        self.failure = failure; writesBeforeFailure = afterWrites
    }
    private func opened() throws -> TranscriptStore {
        if let store { return store }
        let value = try TranscriptStore(root: root)
        try value.recoverInterruptedSessions()
        store = value; return value
    }
    func save(_ capture: SessionPersistence.Capture) throws {
        let store = try opened()
        store.failAt = writesBeforeFailure > 0 ? nil : failure
        if writesBeforeFailure > 0 { writesBeforeFailure -= 1 }
        var value = capture.metadata
        value.snapshot = try capture.snapshot.encoded()
        value.searchableText = capture.snapshot.retainedText
        try store.save(value)
    }
    func read() throws -> [SavedSession] { try opened().loadAll() }
    func metadata() throws -> [SavedSession] { try opened().loadAll(includeSnapshots: false) }
    func load(_ id: UUID) throws -> SavedSession { try opened().load(id: id) }
    func discardUnused(_ id: UUID) throws {
        let store = try opened(); store.failAt = failure
        try store.discardUnusedCheckpoint(id: id)
    }
    func archive(_ id: UUID) throws {
        let store = try opened(); store.failAt = failure
        try store.archive(id: id)
    }
}

/// One in-flight write and one coalesced newest tail; no timer or per-output work.
@MainActor public final class SessionPersistence {
    struct Capture: Sendable {
        var metadata: SavedSession
        let snapshot: RenderedSnapshot
    }
    public let root: URL
    private let worker: StoreWorker
    private var pending: Capture?
    private var writing = false
    private var waiters: [CheckedContinuation<Void, Error>] = []
    private var error: Error?
    public var onError: ((String) -> Void)?
    public private(set) var successfulWrites = 0
    public private(set) var capturedCompletions = 0
    public var hasUnsavedOutput: Bool { pending != nil || writing || error != nil }
    public init(root: URL) { self.root = root; worker = StoreWorker(root: root) }
    public func checkpoint(id: UUID, snapshot: RenderedSnapshot, record: CommandRecord?, directory: String,
                           archived: Bool = false, draft: EditableDraft? = nil) {
        guard record != nil || draft?.text.isEmpty == false else { return }
        capturedCompletions += 1
        submit(Capture(metadata: SavedSession(id: id, directory: record?.directory ?? directory,
            title: record?.text ?? "", result: record?.exitStatus, archived: archived,
            snapshot: Data(), searchableText: "", draft: draft), snapshot: snapshot))
    }
    public func checkpointSaved(_ metadata: SavedSession, snapshot: RenderedSnapshot, archived: Bool, draft: EditableDraft? = nil) {
        guard metadata.archiveEligible else { return }
        var value = metadata
        value.updated = Date(); value.archived = archived; value.draft = draft
        submit(Capture(metadata: value, snapshot: snapshot))
    }
    private func submit(_ value: Capture) {
        pending = value; error = nil
        pump()
    }
    private func pump() {
        guard !writing, let value = pending else { return }
        pending = nil; writing = true
        Task {
            do {
                try await worker.save(value)
                successfulWrites += 1; writing = false
                if pending != nil { pump() } else { finish(nil) }
            } catch {
                writing = false
                // A newer completion includes the retained tail; preserve that for retry.
                if pending == nil { pending = value }
                self.error = error
                finish(error)
                onError?(error.localizedDescription)
            }
        }
    }
    private func finish(_ error: Error?) {
        let waiting = waiters; waiters.removeAll()
        for waiter in waiting {
            if let error { waiter.resume(throwing: error) } else { waiter.resume() }
        }
    }
    public func flush() async throws {
        if let error { throw error }
        if !writing && pending == nil { return }
        try await withCheckedThrowingContinuation { waiters.append($0) }
    }
    public func retry() { error = nil; pump() }
    public func savedSessions() async throws -> [SavedSession] {
        try await flush(); return try await worker.read()
    }
    public func history(excluding id: UUID) async throws -> [SavedSession] {
        try await worker.metadata().filter { $0.archived && $0.archiveEligible && $0.id != id }
    }
    public func loadArchive(_ id: UUID) async throws -> (SavedSession, RenderedSnapshot) {
        let value = try await worker.load(id)
        guard value.archived && value.archiveEligible else { throw CocoaError(.fileReadNoSuchFile) }
        return (value, try RenderedSnapshot.decode(value.snapshot))
    }
    public func stableSave(_ id: UUID) async -> SavedSession? {
        try? await worker.load(id)
    }
    public func abandonPending() async {
        pending = nil; error = nil
        if writing { try? await flush() }
        pending = nil; error = nil
    }
    public func archiveStable(_ id: UUID) async throws {
        await abandonPending()
        try await worker.archive(id)
    }
    public func archive(_ id: UUID) async throws {
        try await flush()
        try await worker.archive(id)
    }
    public func discardUnusedCheckpoint(_ id: UUID) async throws {
        try await flush(); try await worker.discardUnused(id)
    }
    public func injectFailure(_ point: TranscriptStore.FailurePoint?, afterWrites: Int = 0) async {
        await worker.setFailure(point, afterWrites: afterWrites)
    }
}
