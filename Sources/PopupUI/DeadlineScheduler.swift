import Foundation

/// One wakeup for ordinary/recovery archive expiry and draft grace; no per-item timers.
@MainActor public final class DeadlineScheduler {
    private var work: DispatchWorkItem?
    public private(set) var scheduledDelay: TimeInterval?
    public var onFire: (() -> Void)?
    public init() {}
    public func schedule(draftDelay: TimeInterval?, archiveDate: Date?, now: Date = Date()) {
        cancel()
        let delays = [draftDelay, archiveDate.map { $0.timeIntervalSince(now) }].compactMap { $0 }
        guard let delay = delays.min() else { return }
        scheduledDelay = max(0, delay)
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.work = nil; self.scheduledDelay = nil; self.onFire?()
        }
        work = item
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, delay), execute: item)
    }
    public func cancel() { work?.cancel(); work = nil; scheduledDelay = nil }
}
