## Context

See proposal.md for motivation and the five delta specs for the behavior contract. Inspection found only OpenSpec configuration, installed workflow skills, and .gitignore; there is no application, build configuration, test suite, or existing capability to extend. This is a greenfield local macOS app that must coexist with kitty without modifying its configuration. Design is required because process lifetime, terminal rendering, durable output, and deletion deadlines cross module boundaries.

## Goals / Non-Goals

**Goals:** Separate view, shell, and archive lifetimes; make transitions deterministic; preserve output plus fresh-shell continuation; keep hidden operation event-driven and memory bounded.

**Non-Goals:** Embedding kitty itself, exact restoration of shell variables or old processes, survival of jobs through app quit/reboot, cloud synchronization, or a permanent helper daemon. No Apple-account requirement is part of the product specification. Full-screen application history is terminal-screen history, not reconstruction of program-internal state.

## Decisions

### 1. Native application with isolated terminal adapter

Use Swift, AppKit NSStatusItem and an anchored NSPopover, with a SwiftTerm adapter for terminal emulation and a native zsh pseudo-terminal backend. Create a Swift package for testable core modules and a small macOS app target/bundle. Pin a compatible SwiftTerm release during implementation; the exact deployment target is selected from the installed toolchain and dependency requirements and documented before building.

Use an accessory application with no Dock entry. A configurable registered global shortcut toggles the popup. AppKit owns focus/dismissal; transient navigation to History or details does not trigger session disposal. The popup has terminal, history, and archive-detail routes of equal outer size. A detail affordance opens a selected archive's metadata, countdown, and actions without activating its shell.

Alternatives: kitty remote control still yields a separate window and does not supply an embedded terminal; Electron adds a browser runtime; a SwiftUI-only menu extra offers less explicit lifecycle control. SwiftUI can be used for incidental views but is not required.

### 2. One session owner independent of visibility

The app owns one live session at a time. SessionCoordinator holds shell/PTY, parser, output sink, command status, draft, directory, star, Keep idle, and completion acknowledgement independently of view attachment. Shell state includes starting, idle, running, completed-unread, closing, and closed; visibility and Keep idle are separate properties, not mutually exclusive states.

Serialize shell events, input, dismissal, expiry, and archive activation through a single lifecycle owner. Process shell-start and command-start events before permitting destructive idle handling. Unknown integration state retains the session conservatively with a text explanation; missing hooks must never cause work to be classified idle by silence.

Dismissal priority: active/uncertain jobs -> retain; Keep idle -> retain; draft -> schedule five-minute grace; safely idle -> archive then stop; untouched blank -> discard. Completion while hidden retains the shell and sets unread status. Opening its terminal acknowledges completion. If the user reopens and starts another command, running rules apply again. An empty displayed history screen does not acknowledge completion or close the terminal.

Archive activation uses the same coordinator: block while running/uncertain or Keep idle; otherwise display a small explanatory warning and durably archive any draft/used session, then activate the target. The warning is informational, not an extra confirmation step. Blank sessions can be replaced directly. Fetch target data before retiring the source; handle persistence errors without losing the current session.

Alternatives: retaining every archive as a shell violates the resource goal; reconstructing sessions by rerunning old commands has unacceptable side effects.

### 3. Scoped zsh integration and job ownership

Launch an interactive zsh with a per-app startup shim that sources the user's real startup files in their usual order and installs additive hooks, without writing to .zshrc. Respect ZDOTDIR and normal startup behavior. Use preexec/precmd for command boundaries and exit status, and ZLE integration to capture BUFFER and cursor changes, including multiline drafts and pasted input. Restore drafts through ZLE buffer assignment after the first prompt, never by sending text plus Enter.

Use a private per-session control channel for structured hook events, kept separate from terminal output. Hooks preserve the command's original exit status and existing user hooks. Query the shell's jobs at relevant events and track foreground/background process ownership; suspended and background work keep the session non-disposable. A prompt alone is insufficient. Hooks inside nested shells and exec require explicit integration tests; lack of reliable status retains work rather than killing it.

Session process ownership must include pipeline children and background jobs in separate process groups. On Close without saving or explicit app quit, terminate only owned processes, allow a bounded graceful exit, then force remaining owned processes to stop and reap children. Do not use name-based process killing. The app stops accepting input during shutdown. Detached descendants need a verified ownership strategy; this is a required early process-backend validation, not a promise based solely on killing the shell PID.

Alternative: process polling alone cannot capture command identity, drafts, shell builtins, or accurate exit status and causes avoidable background work.

### 4. Transcript continuation without executing historical output

Store an append-only terminal output/event log (including size changes) and a searchable text representation incrementally. Maintain bounded parsed screen/scrollback state while live. Persist stable styled transcript chunks/checkpoints so reopening does not require replaying an entire training log. The history presentation and fresh terminal share one scrollable visual surface: old chunks are readable above the live prompt, with continuous selection/copy behavior and no separate read-only side panel. A terminal adapter spike must verify chunked history insertion/virtualization and draft restoration before UI polish.

Historical escape sequences must never reach the new PTY or perform clipboard writes, external requests, terminal query replies, or other historical side effects. Reconstruct visual history offline with side effects disabled. Fresh-shell startup output appears after the saved transcript followed by its real prompt; don't replay an old editable prompt as the active prompt. Preserve colors and readable output; terminal-specific kitty protocols are not implicitly guaranteed. Full-screen programs retain representable screen/output events, not their old interactive program state.

Reopening extends the same logical session ID. New shell segments are appended and the last command title changes only on execution. Saved drafts retain text and cursor; sessions that never executed a command use a neutral Untitled session title. If a saved directory no longer exists, use home and show a small notice. Close without saving on a resumed session discards that logical session, including its prior transcript; starred protection is checked at action time.

Alternative: feeding raw old output into a live terminal is simple but can trigger side effects, reconstruct an incorrect cursor state, and exhaust memory on large transcripts.

### 5. Local storage and deadline scheduling

Use SQLite for metadata and full-text search, plus per-session transcript chunks in Application Support. Metadata includes ID, creation/last archival time, last command, directory, result, star state, optional draft/cursor, archive state, expiresAt, deletedAt, deleteAfter, and remaining retention at manual deletion. Keep live state and archived eligibility distinct so a resumed session is not simultaneously offered by Reopen last or expired mid-command.

Transactionally mark archive completion only after transcript writes succeed. Keep a recovery record for interrupted live work and flush incrementally; normal quit snapshots existing work before terminating it. On next launch interrupted work is readable history, never silently restarted. Use tombstones/retryable file cleanup so metadata updates and file removal can recover from crashes. Storage-full/write failures retain the live session and surface an error rather than pretending archival succeeded.

Normal archival starts a seven-day expiry. Starring clears it; each unstarring sets now + seven days. Manual individual deletion assigns now + 30 minutes; restoring uses the remaining normal retention captured at deletion. This pause-on-restore rule is a proposed minor default to avoid restoring an already-expired item. Starred records cannot enter Recently deleted. Bulk archive deletion defaults recovery off every invocation and permanently purges unstarred archives, or assigns the common 30-minute deadline when opted in. Recently deleted Delete all always purges that section and does not affect ordinary history.

Use one reschedulable nearest-deadline timer for archive, recovery, and hidden-draft deadlines. Expiry queries use indexed deadlines; star/delete/restore events recompute the nearest deadline. Run overdue processing on launch/wake and before presenting history. Use wall-clock timestamps for persisted retention; hidden draft grace uses elapsed duration while running and is rechecked on wake. There are no repeating per-session timers. Closed/asleep apps clean up at the next opportunity.

Alternative: per-file timers and permanent filesystem scans add work and complicate restart recovery; an in-memory-only history would lose useful output on quit.

### 6. Lightweight UI and status

Only instantiate a terminal renderer for visible work. Hidden sessions continue draining output and parsing only what is necessary for correctness; offload writes/search to bounded background queues. History uses paginated metadata and search results rather than all transcripts. Output rendering/selection uses bounded chunks with incremental loading. Keep idle is indicated as an icon badge while running/completion remains identifiable; popup text spells out combined states. Session titles truncate by available width and expose full text on hover. Recently deleted is collapsed initially and hidden at count zero.

No numerical idle memory budget has been agreed. Record baseline CPU, wakeups, resident memory, child processes, and memory recovery after repeated sessions. Investigate continuous idle work or growth with total archive/output size before shipping; do not claim measurements that have not been taken.

## Risks / Trade-offs

- [Terminal history virtualization may need adapter work] -> Validate large restored histories, fresh prompts, selection, and copy against the pinned SwiftTerm version before committing to its view integration.
- [Custom zsh prompts and widgets interfere with hooks] -> Additive integration, representative configurations, status-preserving hooks, and conservative unknown-state retention.
- [Background or detached jobs escape shell process groups] -> Early ownership/termination tests for pipelines, &, suspended jobs, exec, nested shells, and detachment; never rely on shell PID termination alone.
- [Hidden output stalls or floods memory] -> Always drain the PTY; stream logs with bounded queues and stress-test verbose commands.
- [Stored terminal controls have side effects] -> Offline parsing with historical effects suppressed; never replay old bytes to a shell.
- [Secret text can appear in ordinary output] -> Keep archives local with user-only file permissions; no automatic cloud transfer or telemetry of transcripts.
- [Expiry and UI actions race] -> Serialize transitions, revalidate star/deletion state inside transactions, and test exact deadline boundaries with an injected clock.
- [Bulk deletion defaults to permanent] -> Clearly label the irreversible outcome and recovery toggle before execution; always spare starred entries.

## Migration Plan

There is no prior application state to migrate. Add versioned storage from the first build. Implement and validate the terminal backend/adapter and pure lifecycle rules first, then persistence and retention, then popup/history integration. Build a local app bundle and verify on the target Mac. Removing the app stops its resident process; retain user archives separately unless explicitly deleted. Future schema changes require forward migration and data backups; no data deletion is an installation step.

## Open Questions

- Exact icon artwork, popup dimensions, and keyboard shortcut default can be chosen during UI implementation without changing the specified behavior.
- Exact minimum macOS release and pinned terminal dependency are set after checking the local toolchain; they do not change the one-process architecture or lifecycle contract.
