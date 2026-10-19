## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 07; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Add equal-size terminal/history routes, Back, a scrollable metadata list, and Reopen last ordered by last archival time

Add equal-size terminal/history routes, Back, a scrollable metadata list, and Reopen last ordered by last archival time. History has no pagination; each saved transcript is capped at 2,000 rendered rows. Order every item by archive time, newest first. Only one terminal session is open at a time and archival is serialized, so no separate tie-breaking policy is needed. Browsing is distinct from activation and must not acknowledge terminal completion.

### 2. Show bounded saved output alongside a fresh shell and replace the same archive

Install the proven colored snapshot cells directly into the fresh terminal display before shell startup, preserving meaningful row extents, hard/soft wrapping and the prompt continuation boundary. Show one continuous terminal without saved/live pane labels. Start zsh in the last saved directory; fall back to home with a notice if unavailable. Never restore old runtime state. Preserve logical identity, combine retained old rows with new output, and save only the newest 2,000 rendered rows. Keep live sessions out of archive eligibility. Atomically replace the same entry on rearchival, updating its last-command title, archival time, and applicable expiry; preserve stars and reset an unstarred deadline to seven days from rearchival when retention is available. Immediately remove the original archive and superseded snapshot when the updated archive is durably committed, and place the replacement at the top using its new archive time; there is no user-visible version history. Preserve the original until the replacement commits so a failed save cannot lose it. Retry interrupted file cleanup using the existing storage recovery mechanism. Preserve the previous durable snapshot and retryable current work on failure. Saved and new output share scrolling and selection, and no truncation disclaimer is shown.

### 3. Confirm before discarding unsubmitted input; titles follow executed commands

Titles follow executed commands, never drafts; use Untitled session for a live session before execution and expose full truncated titles on hover. That live placeholder does not make an unused session eligible for History. When archive activation would discard unsubmitted prompt input, ask for confirmation first. Cancel returns to the live terminal with its shell and draft intact; confirmation proceeds with the switch. Treat uncertain draft state as requiring confirmation rather than assuming the prompt is empty. This uses the app's existing inline confirmation behavior; draft capture is not required.

### 4. Validate the target before changing the source

Read and decode the selected archive and validate its snapshot for restoration before saving, archiving, stopping, or removing the current session. A missing, unreadable, corrupt, or unsupported target shows an error and leaves the original shell, work, output, and draft untouched. Apply this ordering to both History selection and Reopen last. After validation, obtain any required confirmation and recheck source identity and activity before committing the switch. Do not open two live shells concurrently.

Warn and ask for confirmation when the source has active or uncertain work. Explain that attached work will stop and only the last successfully saved completed-command state will be archived; the current task's command, metadata, partial output, and shutdown output will be discarded. Use the existing quit preservation rules, including resolving pending completed-command saves and respecting detached work. Cancel preserves the original session. After confirmation, commit any required source archive before retiring its shell, then open the validated target. If the first command of the current session is still running and no command has completed, stop the session after confirmation and create no source archive; discard its command, partial output, and shutdown output. The confirmation must explain that nothing from this session will be archived in that case. A source save failure preserves the live source and permits retry. Draft confirmation permits discarding unsubmitted text but does not execute or save it as a command.

### 5. Preserve reopened content without a new command and allow shell startup retry

If a reopened history item is archived again without executing another command, preserve its previous title and retained output, update its archive time, and move the same logical item to the top. Fresh shell startup and an unused prompt must not erase or replace its saved title or output.

If the transcript loads successfully but the fresh shell fails to start, retain the displayed historical output and both the selected archive and any committed source archive. Show the startup error and offer retry without duplicating archives or replaying historical commands. Retrying must not append another copy of the retained transcript.

### 6. Use one archive eligibility rule for every retirement and recovery path

An archive requires completed-command state or previously retained history from a reopened archive. A completed command that prints nothing still qualifies through its retained command and execution result; prompts, shell startup output, unsubmitted drafts, timestamps, a logical ID, and partial output from an unfinished first command do not qualify. Do not infer eligibility solely from a nonempty title, nonblank screen, or an archived/live flag.

Apply this rule before any archive write in New session, History selection, Reopen last, manual archival, shell exit, quit, and startup recovery. Pressing New session on an untouched session replaces it without writing an archive. Retiring a fresh session during its first command requires the existing confirmation, then discards the session and all interrupted-command metadata, partial output, and shutdown output. If earlier completed work exists, preserve only the last successfully saved completed-command state when stopping active work, including through New session; this supersedes the predecessor New session behavior that saved current and shutdown output. Reopened sessions retain their existing useful history even if their first new command is interrupted.

Resolve pending saves for already completed commands before deciding what can be preserved. Empty idle-hide/quit checkpoints must not later become archives through recovery. Discard any proven unused checkpoint for the retired source identity, including when its archival flag has already changed during recovery, and ensure pending writes cannot recreate it after disposal. A persistence failure must leave a live source usable and retryable. Recovery must distinguish unused checkpoints from genuine completed work and retained historical content; a blanket deletion of all empty-title archives is not an eligibility rule.

Verification must compare the complete History contents and durable storage before and after each transition, then reopen storage to check recovery. Checking only that one expected source ID disappeared is insufficient. Include repeated empty New session actions, first-command interruption with visible output, idle-hide/quit checkpoints, recovery flag changes, cancellation, failure/retry, and reopened sessions with useful prior output.

## Risks / Trade-offs

- [Failed switch loses source] -> Fetch target before retiring source and commit source archive durably.
- [Repeated reopening duplicates output] -> Track logical ID and atomic snapshot replacement; verify repeated saves leave one entry with no duplicated rows or old versions.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
