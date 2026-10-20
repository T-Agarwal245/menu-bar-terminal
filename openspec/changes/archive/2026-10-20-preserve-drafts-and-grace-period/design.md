## Context

See proposal.md for motivation. History and automatic idle lifecycle are implemented and archived. Shell integration currently reports only empty/nonempty input through additive ZLE hooks. TerminalAdapter owns dismissal, generation checks, and archive switching; SessionPersistence and TranscriptStore commit bounded snapshots and metadata. Existing archive eligibility excludes draft-only sessions and must be revised with capture, not bypassed using screen contents or titles.

## Goals / Non-Goals

**Goals:** Preserve reliable editable drafts while releasing idle shells, commit text/cursor with their output generation, and retain the current confirmed active-work switch contract.

**Non-Goals:** Restoring shell variables/processes, replaying commands, saving partial running-command output, changing New session's explicit discard confirmation, implementing later roadmap features, or modifying user zsh/kitty files.

## Decisions

### 1. Extend additive ZLE integration for reliable text and cursor capture

Capture BUFFER and cursor, including multiline/paste, without replacing existing widget behavior or rewriting user configuration. Use structured shell integration rather than scraping rendered text. Treat missing, stale, or failed capture as unknown and retain the idle shell. Restore through ZLE buffer assignment after the first editable prompt, never by sending text plus Enter. This preserves editing semantics and avoids accidental execution. Screen scraping and simulated typing are rejected because displayed text is not reliable editable state.

### 2. Commit draft metadata with the transcript generation

Extend persistence with draft text and cursor and a versioned additive migration. Commit them atomically with directory and bounded colored output. A reliably captured nonempty idle draft is eligible even with no completed command; untouched blank sessions and partial first-command output remain ineligible. Carry this distinction through saving, cleanup, recovery, and reopened-session eligibility. Reuse the existing logical archive identity on rearchival. Restore draft text once through ZLE rather than also retaining a rendered duplicate. Preserve last-command titles and do not synthesize execution records from drafts. A separate draft file or independent write is rejected because failure could pair text/cursor with the wrong output generation.

### 3. Use one reschedulable hidden-draft deadline

Use an injected clock and one deadline service, not polling or a timer per archive. Record uninterrupted hidden duration, reconcile elapsed time after wake, and cancel on terminal opening or session replacement. History browsing alone does not cancel it. Keep idle and active/unknown jobs override timeout. Revalidate session identity, deadline generation, visibility, activity, Keep idle, and capture reliability before commit and retirement. Reuse dismissal cancellation and save-failure handling; return during saving cancels retirement, while return after shutdown begins waits for completion. A fresh draft-only shell follows the same five-minute rule and ends only after its History item is durable.

### 4. Preserve confirmed switching during active work

Load and validate the target before altering the source. Active or uncertain work continues to permit switching after confirmation: resolve pending completion writes and retain only the last successfully saved completed-command state or previously retained history, excluding the interrupted command, metadata, partial output, and shutdown output. A first running command with no retained history creates no source archive. Do not reinterpret in-flight input as an idle draft. Cancel leaves current work unchanged. Blocking all active-work switches is rejected because the existing confirmation path is intentional.

For a safely idle captured draft, explain the transition and save text/cursor with its output and directory before switching, even for a draft-only source. Failed idle capture blocks switching; failed loading or saving retains the source. Keep idle protects automatic dismissal but does not block an explicit switch. Preserve source shutdown ordering, target launch retry, and same-item rearchival behavior.

### 5. Cancel grace on explicit session exit

Explicit session-shell exit overrides grace and Keep idle. Cancel its deadline, save eligible ended state and applicable reliably captured draft metadata, then replace only after successful archival. A stale deadline cannot affect the replacement. Preserve retry behavior if archival fails; untouched empty sessions still create no archive.

### 6. Use New session for explicit save-and-replace

Remove the Archive session button, its callback, and its controller action rather than retaining a redundant control. New session keeps its existing behavior: eligible completed work is saved, drafts and active work require confirmation, and confirmed New session discards the current draft. History switching and five-minute hidden-draft archival remain the paths that save draft text/cursor. Native History setup uses New session so verification exercises the remaining production action.

## Risks / Trade-offs

- [Custom widgets or multiline input break capture] -> Verify representative configurations and retain the shell when reliability is unknown.
- [Timeout races with return, command start, or replacement] -> Serialize lifecycle events and test boundaries with an injected clock and session generation checks.
- [Draft-only archives are removed as unused checkpoints] -> Verify eligibility consistently in saving, cleanup, recovery, and subsequent reopening.
- [Restored draft executes or appears twice] -> Assign editable buffer only after prompt readiness; test multiline input and cursor restoration without execution.

## Migration Plan

Add versioned draft/cursor metadata while retaining existing archives and absent-draft compatibility. Reconcile implementation against current main specs and these deltas. Run focused shell, persistence, lifecycle, and native archive-navigation checks. Rollback must not delete retained output or draft archives. Archive the change only after implementation and acceptance checks pass.
