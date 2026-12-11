import Foundation
import TerminalCore

private actor StoreWorker {
    let root: URL
    private var store: TranscriptStore?
    var failure: TranscriptStore.FailurePoint?
    private var writesBeforeFailure = 0
    let now: @Sendable () -> Date
    init(root: URL, now: @escaping @Sendable () -> Date) { self.root = root; self.now = now }
    func setFailure(_ failure: TranscriptStore.FailurePoint?, afterWrites: Int) {
        self.failure = failure; writesBeforeFailure = afterWrites
    }
    private func opened() throws -> TranscriptStore {
        if let store { return store }
        let value = try TranscriptStore(root: root, now: now)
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
    func star(_ id: UUID, _ starred: Bool, requireArchive: Bool) throws {
        let store = try opened(); store.failAt = failure; try store.setStar(id: id, starred: starred, requireArchive: requireArchive)
    }
    func protect(_ id: UUID) throws -> SavedSession {
        let store = try opened(); store.failAt = failure; return try store.protectArchive(id: id)
    }
    func release(_ id: UUID) throws { try opened().releaseArchive(id: id) }
    func delete(_ id: UUID, discard: Bool) throws {
        let store = try opened(); store.failAt = failure
        if discard { try store.discardSession(id: id) } else { try store.deleteArchive(id: id) }
    }
    func restore(_ id: UUID) throws {
        let store = try opened(); store.failAt = failure; try store.restoreArchive(id: id)
    }
    func purge(_ id: UUID?) throws {
        let store = try opened(); store.failAt = failure
        if let id { try store.purgeArchive(id: id) } else { try store.purgeRecentlyDeleted() }
    }
    func deleteAll(recoverable: Bool) throws {
        let store = try opened(); store.failAt = failure; try store.deleteAllArchives(recoverable: recoverable)
    }
    func retention() throws -> (Date?, Int) {
        let store = try opened(); store.failAt = failure
        let count = try store.expireArchives()
        try? store.retryPendingCleanup()
        return (try store.nextExpiry(), count)
    }
    func search(_ query: String, excluding id: UUID, offset: Int, limit: Int) throws -> HistoryPage {
        try opened().searchHistory(query, excluding:id, offset:offset, limit:limit)
    }
    func inspect(_ id: UUID) throws -> SavedSession { try opened().inspectArchive(id:id) }
    func endInspection(_ id: UUID) throws { try opened().releaseInspection(id:id) }
    func read() throws -> [SavedSession] { try opened().loadAll() }
    func availability(_ id: UUID) throws -> (Bool,Bool) { try opened().historyAvailability(excluding:id) }
    func recoveryMetadata(excluding id: UUID) throws -> [SavedSession] { try opened().recoveryMetadata(excluding:id) }
    func historyMetadata(excluding id: UUID) throws -> [SavedSession] {
        try opened().loadAll(includeSnapshots:false).filter {
            $0.archived && $0.archiveEligible && $0.id != id &&
            ($0.isRecentlyDeleted || $0.starred || $0.expiry.map { $0 > now() } != false)
        }
    }
    func loadEligibleArchive(_ id: UUID) throws -> SavedSession {
        let value = try opened().load(id:id)
        guard value.archived, value.archiveEligible, !value.isRecentlyDeleted,
              value.starred || value.expiry.map({ $0 > now() }) != false else {
            throw TranscriptStore.StoreError(message:"The selected archive has expired or is unavailable.")
        }
        return value
    }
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
    public var onRetentionChanged: (() -> Void)?
    public var onArchivesRemoved: (() -> Void)?
    public init(root: URL, now: @escaping @Sendable () -> Date = Date.init) {
        self.root = root; worker = StoreWorker(root: root, now: now)
    }
    public func setStar(_ id: UUID, starred: Bool, requireArchive: Bool = false) async throws {
        try await worker.star(id, starred, requireArchive: requireArchive); onRetentionChanged?()
    }
    public func protectArchive(_ id: UUID) async throws -> SavedSession {
        let value = try await worker.protect(id); onRetentionChanged?(); return value
    }
    public func releaseArchive(_ id: UUID) async {
        do { try await worker.release(id); onRetentionChanged?() }
        catch { onError?(error.localizedDescription) }
    }
    public func deleteArchive(_ id: UUID) async throws {
        try await worker.delete(id, discard: false); onRetentionChanged?(); onArchivesRemoved?()
    }
    public func restoreArchive(_ id: UUID) async throws {
        defer { onRetentionChanged?(); onArchivesRemoved?() }
        try await worker.restore(id)
    }
    public func purgeArchive(_ id: UUID) async throws {
        try await worker.purge(id); onRetentionChanged?(); onArchivesRemoved?()
    }
    public func purgeRecentlyDeleted() async throws {
        try await worker.purge(nil); onRetentionChanged?(); onArchivesRemoved?()
    }
    public func deleteAllArchives(recoverable: Bool) async throws {
        try await worker.deleteAll(recoverable: recoverable); onRetentionChanged?(); onArchivesRemoved?()
    }
    public func discardSession(_ id: UUID) async throws {
        await abandonPending()
        try await worker.delete(id, discard: true); onRetentionChanged?()
    }
    public func reconcileRetention() async throws -> Date? {
        let (next, removed) = try await worker.retention()
        if removed > 0 { onArchivesRemoved?() }
        return next
    }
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
                onRetentionChanged?()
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
        try await historyContents(excluding: id).archives
    }
    public struct HistoryContents: Sendable {
        public let archives: [SavedSession]
        public let recentlyDeleted: [SavedSession]
    }
    public func historyContents(excluding id: UUID) async throws -> HistoryContents {
        _ = try await reconcileRetention()
        let values = try await worker.historyMetadata(excluding:id)
        return HistoryContents(archives: values.filter { !$0.isRecentlyDeleted },
                               recentlyDeleted: values.filter { $0.isRecentlyDeleted })
    }
    public func historyAvailability(excluding id: UUID) async throws -> (Bool,Bool) { try await worker.availability(id) }
    public func recoveryMetadata(excluding id: UUID) async throws -> [SavedSession] { try await worker.recoveryMetadata(excluding:id) }
    public func searchHistory(_ query: String, excluding id: UUID, offset: Int = 0, limit: Int = 40) async throws -> HistoryPage {
        _ = try await reconcileRetention()
        return try await worker.search(query, excluding:id, offset:offset, limit:limit)
    }
    public func inspectArchive(_ id: UUID) async throws -> (SavedSession, RenderedSnapshot) {
        _ = try await reconcileRetention()
        let value = try await worker.inspect(id)
        do {
            let snapshot = try RenderedSnapshot.decode(value.snapshot)
            onRetentionChanged?()
            return (value,snapshot)
        } catch { try? await worker.endInspection(id); throw error }
    }
    public func endInspection(_ id: UUID) async {
        do { try await worker.endInspection(id); onRetentionChanged?(); onArchivesRemoved?() }
        catch { onError?(error.localizedDescription) }
    }
    public func loadArchive(_ id: UUID) async throws -> (SavedSession, RenderedSnapshot) {
        _ = try await reconcileRetention()
        let value = try await worker.loadEligibleArchive(id)
        guard value.archived && value.archiveEligible && !value.isRecentlyDeleted else { throw CocoaError(.fileReadNoSuchFile) }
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
        onRetentionChanged?()
    }
    public func archive(_ id: UUID) async throws {
        try await flush()
        try await worker.archive(id)
        onRetentionChanged?()
    }
    public func discardUnusedCheckpoint(_ id: UUID) async throws {
        try await flush(); try await worker.discardUnused(id)
    }
    public func injectFailure(_ point: TranscriptStore.FailurePoint?, afterWrites: Int = 0) async {
        await worker.setFailure(point, afterWrites: afterWrites)
    }
}
