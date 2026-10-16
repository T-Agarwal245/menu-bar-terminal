## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 05; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use versioned SQLite metadata and full-text-search-ready text extraction with per-session append-only transcript/event chunks in Application Support

Use versioned SQLite metadata and full-text-search-ready text extraction with per-session append-only transcript/event chunks in Application Support. Stream size events and parsed checkpoints through bounded background queues.

### 2. Transactionally mark an archive complete after its output flush succeeds

Transactionally mark an archive complete after its output flush succeeds. Persist a recovery record during live work; on normal quit snapshot useful work before terminating owned processes. On next launch interrupted work becomes history only.

### 3. Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files

Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files. Reserve optional draft/star/deadline fields with schema defaults, but do not expose later UI or claim later feature support.

## Risks / Trade-offs

- [Storage fills or app exits between writes] -> Fault-inject failed writes and interrupted metadata/file cleanup.
- [Output overwhelms queues] -> Stress hidden logs and verify bounded buffers without silent data loss.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
