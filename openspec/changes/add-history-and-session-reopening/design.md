## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 06; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time

Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time. Browsing is distinct from activation and must not acknowledge terminal completion.

### 2. Use the adapter proven earlier to combine old chunks and fresh-shell startup output in one scrollable surface

Use the adapter proven earlier to combine old chunks and fresh-shell startup output in one scrollable surface. Preserve logical ID and append new shell segments; keep live sessions out of archive eligibility. Fall back to home with a notice if the directory is missing.

### 3. Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover

Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover. Initially refuse switches with drafts, since draft capture is not yet available. Later draft work explicitly relaxes this guard.

## Risks / Trade-offs

- [Failed switch loses source] -> Fetch target before retiring source and commit source archive durably.
- [Repeated reopening duplicates output] -> Track logical ID and shell segments and verify repeated extensions.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
