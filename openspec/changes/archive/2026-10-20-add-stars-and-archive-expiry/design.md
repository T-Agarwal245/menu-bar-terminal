## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 10. Its prerequisite preserve-drafts-and-grace-period is implemented and archived. TranscriptStore already has unused starred and deadline columns and a garbage-file cleanup mechanism; TerminalAdapter currently owns draft scheduling. SavedSession and save/read paths do not yet expose Star or expiry, and opening an archive currently leaves its stored archived flag set until a later save.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Store star and expiry state in SQLite and revalidate inside destructive transactions

Store authoritative Star and expiry state in SQLite and revalidate inside every destructive transaction. Star changes apply immediately to the logical session, including pending transcript saves; transcript writes must preserve the latest Star state rather than overwrite it with captured metadata. A successful Star change cancels expiry, and every subsequent unstar sets a fixed wall-clock deadline of now + 604800 seconds (168 elapsed hours), without calendar or daylight-saving arithmetic. Surface persistence failures rather than report protection that was not recorded. Starred content must never be deleted by manual deletion, discard, or expiry.

Once target loading/validation and any required user confirmation succeed, acquire expiry protection for the target atomically before source saving or shutdown. Recheck eligibility in that transaction; a target already removed cannot be opened and leaves the source untouched. Hold protection through switching and while live, even if its stored archived flag remains set. Record activation durably so startup recovery can rearchive interrupted live content with a fresh retention period rather than immediately expiring its old checkpoint. Release it if activation is canceled or fails, then reconcile the existing deadline. Rearchiving an unstarred session starts a fresh period; a starred session retains no expiry. Star alone does not make an untouched empty session archive-eligible.

### 2. Extend the existing deadline service to the nearest indexed archive or draft deadline

Consolidate the current adapter-owned draft timer into one scheduler for the nearest eligible archive or draft deadline. Keep draft grace semantics intact; archive expiry uses persisted wall-clock timestamps. Use indexed expiry queries and one reschedulable wakeup, recomputing after state changes and reconciling overdue work on launch, wake, and before History. Process every eligible overdue entry, including equal deadlines; timestamps need not be unique. Recovery deadlines join the same scheduler in the next change. Do not retain a second draft timer, per-archive timers, continuous scans, or polling loops.

### 3. Add Star and overflow Close without saving with protection checked at action time

Add a Star toggle in the terminal and on every History item, plus overflow Close without saving, with protection checked at action time. Star/unstar changes must not alter archive ordering timestamps; only rearchiving moves the entry to the top. Discard removes the entire logical transcript, including prior resumed segments, without a recovery entry. Until recovery actions exist, provide a clearly labeled permanent individual archive delete for unstarred archives; the next change replaces that temporary behavior with recoverable deletion.

### 4. Preserve Star through exit archival

Star protects deletion and expiry, not shell lifetime or archival. Explicit session-shell exit immediately archives the entire ended logical session with its star preserved before creating a new session with default flags. Keep idle and grace do not defer this transition. A starred exit archive has no expiry; an unstarred exit archive receives the normal seven-day deadline. Close without saving remains a separate destructive session action and never dismisses the popup; it is not the removed popup Close button.

### 5. Commit logical deletion before retryable file cleanup

Within the serialized destructive transaction, recheck Star, activation/live protection, and expiry or manual-deletion eligibility, enqueue snapshot files in the existing garbage mechanism, and remove the session metadata. After commit, the item is absent from History and Reopen last; physical file deletion is retryable. An interruption before commit preserves the item; an interruption or file-cleanup failure after commit leaves durable cleanup work for reconciliation after restart. Cleanup must not resurrect an item or remove a replacement snapshot.

## Risks / Trade-offs

- [Expiry races with star, activation, or discard] -> Serialize lifecycle events and check protection/eligibility transactionally.
- [Clock or filesystem interruption] -> Persist wall-clock expiry and use retryable cleanup, exercising launch/wake reconciliation.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. Use a versioned additive migration over the existing starred/deadline columns and add the required expiry index. At the first successful retention migration, assign every existing eligible unstarred archive a deadline of migration time + 604800 seconds, regardless of age; preserve starred archives without deadlines. Commit the migration version and deadlines atomically so restart or retry cannot extend the grace period again. Star does not bypass existing empty-session eligibility. Preserve existing archives; rollback must not delete user output. Archive only after implementation and its acceptance checks pass.
