## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 06; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Store versioned bounded colored snapshots and metadata in Application Support

Use SQLite metadata and versioned per-session snapshots in the format proven by the adapter harness. Each saved session retains at most the newest 2,000 rendered rows, including captured screen rows, with resolved foreground/background colors, meaningful cell extents, hard/soft wrap boundaries and the continuation boundary needed to avoid an old idle prompt or unused-screen gap. Refresh snapshots and recovery records incrementally through bounded queues; do not retain an unlimited raw-output archive. Derive searchable output and command text only from retained content, replacing stale index entries when rows are discarded. Keep last-command title and directory/result metadata separately for presentation. Follow normal terminal screen behavior and show no truncation disclaimer.

### 2. Transactionally mark an archive complete after its output flush succeeds

Transactionally mark an archive complete after its output flush succeeds. Persist a recovery record during live work; on normal quit snapshot useful work before terminating owned processes. On next launch interrupted work becomes history only.

### 3. Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files

Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files. Reserve optional draft/star/deadline fields with schema defaults, but do not expose later UI or claim later feature support.

### 4. Archive explicit exit before replacing the session

Extend the explicit-exit transition from embed-interactive-terminal: once the session shell has actually exited, drain final output and immediately flush/commit its logical session as an archive before creating the fresh session. This is independent of popup visibility and all retention flags, with no idle or grace-period wait. Later Keep idle, draft grace, and Star features must preserve this precedence. Preserve applicable metadata on the ended archive; replacement gets a new session identity and default flags. A failed save cannot retain an already-exited shell: retain the ended transcript and recovery state, show an error, and retry archival before replacement rather than silently discarding it or claiming success. Nested-shell exit and app shutdown do not invoke this transition.

## Risks / Trade-offs

- [Storage fills or app exits between writes] -> Fault-inject failed writes and interrupted metadata/file cleanup.
- [Output overwhelms queues] -> Stress hidden logs and verify bounded buffers without dropping content inside the retained tail; intentional removal of older rows follows the agreed cap.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.

## New session storage integration

Extend add-new-session-action: commit the current transcript before irreversible replacement; if saving fails while the shell is live, retain it and offer retry. After confirmed active shutdown, drain and commit final output before launching the fresh shell. If final archival fails after exit, preserve recovery data and retry before replacement. Serialize this with explicit-exit archival to avoid duplicate shells or archives.
