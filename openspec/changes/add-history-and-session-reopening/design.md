## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 07; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time

Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time. Browsing is distinct from activation and must not acknowledge terminal completion.

### 2. Show bounded saved output alongside a fresh shell and replace the same archive

Install the proven colored snapshot cells directly into the fresh terminal display before shell startup, preserving meaningful row extents, hard/soft wrapping and the prompt continuation boundary. Show one continuous terminal without saved/live pane labels. Start zsh in the last saved directory; fall back to home with a notice if unavailable. Never restore old runtime state. Preserve logical identity, combine retained old rows with new output, and save only the newest 2,000 rendered rows. Keep live sessions out of archive eligibility. Atomically replace the same entry on rearchival, updating its last-command title, archival time, and applicable expiry; preserve stars and reset an unstarred deadline to seven days from rearchival when retention is available. Delete the superseded snapshot after a successful commit; there is no user-visible version history. Preserve the previous durable snapshot and retryable current work on failure. Saved and new output share scrolling and selection, and no truncation disclaimer is shown.

### 3. Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover

Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover. Initially refuse switches with drafts, since draft capture is not yet available. Later draft work explicitly relaxes this guard.

## Risks / Trade-offs

- [Failed switch loses source] -> Fetch target before retiring source and commit source archive durably.
- [Repeated reopening duplicates output] -> Track logical ID and atomic snapshot replacement; verify repeated saves leave one entry with no duplicated rows or old versions.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
