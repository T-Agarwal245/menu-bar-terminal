## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 12; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use SQLite full-text search over incrementally extracted text and paginated metadata/results

Use SQLite full-text search over incrementally extracted text and paginated metadata/results. Filter deleted, expired, and live sessions consistently with Reopen last. Never load all transcripts to search.

### 2. Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars

Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars. Open details without activating a shell. Compute countdown text when visible through the shared scheduler/presentation updates rather than one timer per archive.

### 3. Stream full transcript copy/export from stored text/chunks, combining prior and current segments

Stream full transcript copy/export from stored text/chunks, combining prior and current segments. Preserve selected-output copy in the terminal surface and avoid making complete export depend on display scrollback limits or a running PTY.

## Risks / Trade-offs

- [Search indexes expose ineligible records] -> Exercise expiry/delete/restore/star transitions against search.
- [Export loads huge logs into the renderer] -> Stream file export and verify complete output independently of bounded display buffers.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
