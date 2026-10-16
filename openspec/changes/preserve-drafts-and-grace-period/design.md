## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 08; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use additive ZLE hooks/widgets to capture BUFFER and cursor, including multiline/paste, without rewriting the user configuration or replacing existing widget behavior

Use additive ZLE hooks/widgets to capture BUFFER and cursor, including multiline/paste, without rewriting the user configuration or replacing existing widget behavior. Restore via ZLE buffer assignment after the first prompt; never send text plus Enter.

### 2. Persist draft and cursor with the same transcript transaction

Persist draft and cursor with the same transcript transaction. Implement hidden grace through a single reschedulable deadline service and injected clock; reopening cancels it and Keep idle overrides it. Active/unknown jobs win over timeout. Use elapsed hidden duration while running and reconcile after wake.

### 3. Replace the temporary always-retain draft contract with the precise grace behavior

Replace the temporary always-retain draft contract with the precise grace behavior. Once reliable capture exists, source drafts may be saved during archive activation; failed capture retains the old guard.

### 4. Cancel grace on explicit session exit

Explicit session-shell exit takes precedence over draft grace and Keep idle: cancel the ended session deadline and archive immediately before starting a fresh session. Preserve reliably captured draft metadata where applicable without waiting for a timeout. A stale deadline must never archive or terminate the replacement. Preserve failed-archive retry behavior from persist-session-transcripts.

## Risks / Trade-offs

- [Custom widgets or multiline input break capture] -> Test representative configurations and preserve unknown-state fallback.
- [Timeout races with return or command start] -> Serialize events and verify exact boundaries with an injected clock.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
