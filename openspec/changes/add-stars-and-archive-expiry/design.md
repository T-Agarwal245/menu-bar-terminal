## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 09; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Store star and expiry state in SQLite and revalidate inside destructive transactions

Store star and expiry state in SQLite and revalidate inside destructive transactions. Star clears expiry; every unstar sets now + seven days; a resumed archive keeps its star and is excluded from expiry while live.

### 2. Extend the existing deadline service to the nearest indexed archive or draft deadline

Extend the existing deadline service to the nearest indexed archive or draft deadline. Recompute after state changes and reconcile overdue work on launch/wake/before history. Recovery deadlines join the same service in the next change; no per-archive polling.

### 3. Add Star and overflow Close without saving with protection checked at action time

Add Star and overflow Close without saving with protection checked at action time. Discard removes the entire logical transcript, including prior resumed segments, without a recovery entry. Until recovery actions exist, provide a clearly labeled permanent individual archive delete for unstarred archives; the next change replaces that temporary behavior with recoverable deletion.

### 4. Preserve Star through exit archival

Star protects deletion and expiry, not shell lifetime or archival. Explicit session-shell exit immediately archives the entire ended logical session with its star preserved before creating a new session with default flags. Keep idle and grace do not defer this transition. A starred exit archive has no expiry; an unstarred exit archive receives the normal seven-day deadline. Close without saving remains a separate destructive session action and never dismisses the popup; it is not the removed popup Close button.

## Risks / Trade-offs

- [Expiry races with star, activation, or discard] -> Serialize lifecycle events and check protection/eligibility transactionally.
- [Clock or filesystem interruption] -> Persist wall-clock expiry and use retryable cleanup, exercising launch/wake reconciliation.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
