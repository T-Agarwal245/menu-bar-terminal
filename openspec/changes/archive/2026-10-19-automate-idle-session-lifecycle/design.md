## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 08; predecessor activity tracking, persistence, and History are implemented. The updated delta specs govern dismissal failure choices and reopening races.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Serialize shell events, visibility, persistence outcomes, and activation through one session owner

Serialize shell events, visibility, persistence outcomes, and activation through one session owner. Keep starting/idle/running/completed-unread/closing/closed separate from visibility and Keep idle.

### 2. Process shell-start and command-start events before destructive handling

Add a minimal additive ZLE empty/nonempty-buffer indication in this increment, preserving existing widgets. Full draft text/cursor capture, restoration, and five-minute expiry remain in the next change. Archive switching continues to ask for confirmation before discarding a draft. Missing or unreliable input indication is uncertain state and retains the shell. Process shell-start and command-start events before destructive handling. Dismissal priority is active/uncertain -> retain; Keep idle -> retain; draft/unknown input -> retain pending capture; safely idle -> archive then stop; untouched blank -> discard.

### 3. Hidden completion retains the shell until its terminal is opened and later dismissed idle

Hiding running work does not save or stop it. Command completion automatically saves its bounded output and metadata through the persistence contract, even while hidden; failures show the shared save-error popup. Hidden completion retains the shell until its terminal is opened and later dismissed idle. Keep idle is per-session and never inherited by a new session. Display combined icon state plus text; History browsing alone does not acknowledge completion.

### 4. Keep explicit exit separate from dismissal

Keep idle and active/uncertain-state retention govern dismissal, not an already-completed explicit session-shell exit. Preserve the immediate archive-before-replacement transition from persist-session-transcripts regardless of flags or visibility; never wait for reopening or idle dismissal. Reset Keep idle on the fresh session. A rejected exit or nested-shell exit does not count as session termination.

## Risks / Trade-offs

- [Dismissal races with execution or write failure] -> Serialize transitions and retain on uncertain state or persistence failure.
- [Untracked drafts are lost] -> Conservatively retain on dismissal and preserve confirmation before explicitly switching away from a draft.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.

### 5. Dismissal saving and retirement

Opening the terminal while dismissal saving is pending cancels retirement. Once shutdown starts, reopening waits for shutdown and starts a fresh shell. Otherwise retirement leaves no replacement running until the next terminal opening. Save failure defaults to retaining the hidden shell with Keep idle enabled. Stable-save fallback archives only confirmed durable content; failure repeats the choices. Discard abandons pending unsaved output while preserving any durable checkpoint for recovery. Error actions are scoped to the failed shell identity. History browsing does not acknowledge completion or cancel retirement.
