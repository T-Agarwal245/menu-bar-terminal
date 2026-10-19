## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 12; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use SQLite full-text search over text extracted at save events and paginated metadata/results

Use SQLite full-text search over retained command/output text and paginated metadata/results. Replace index entries transactionally when snapshots change, removing discarded or superseded text. Filter deleted, expired, and live sessions consistently with Reopen last. Never load all transcripts to search.

### 2. Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars

Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars. Open details without activating a shell. Compute countdown text when visible through the shared scheduler/presentation updates rather than one timer per archive.

### 3. Copy and export only the retained output

Copy-all and text-file export use the current retained snapshot, capped at the newest 2,000 rendered rows across old and new output. Export readable plain text without control sequences; colors remain in the saved viewing format. Preserve native selection/copy across saved and live output in the continuous terminal, with snapshot-only inspection/export remaining available without starting a shell. No shell is required to inspect or export archives, no discarded content is recovered, and no truncation notice is shown.

## Risks / Trade-offs

- [Search indexes expose ineligible records] -> Exercise expiry/delete/restore/star transitions against search.
- [Export loads huge logs into the renderer] -> Export the bounded retained text and verify discarded/superseded content is absent.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
