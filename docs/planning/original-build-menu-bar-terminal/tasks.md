## 1. Native foundation and terminal feasibility

- [ ] 1.1 Create the Swift core package, macOS app target, and reproducible local app-bundle build; select and document the minimum macOS version and verify a clean build on the target Mac.
- [ ] 1.2 Pin SwiftTerm behind a terminal adapter and prove styled saved output followed by a fresh shell prompt in one scrollable terminal surface; verify selection, copy, resizing, and a large incrementally loaded transcript without replaying old commands.
- [ ] 1.3 Implement PTY launch, asynchronous output draining, resize, input, and child-exit notifications; verify interactive zsh and a hidden verbose command complete without blocking.
- [ ] 1.4 Establish process ownership and bounded graceful/forced shutdown; verify foreground commands, pipelines, background and suspended jobs, nested shells, exec, and detached descendants are stopped on quit without touching an unrelated terminal.

## 2. Shell integration and lifecycle core

- [ ] 2.1 Add app-scoped zsh startup integration that preserves user startup order, ZDOTDIR, aliases, prompt, and hooks; verify representative .zshrc configurations work without modifying user files or kitty settings.
- [ ] 2.2 Add structured command-start, prompt/exit-status, working-directory, and job-state events; verify silent commands, failures, builtins, background jobs, and uncertain integration never become incorrectly disposable idle sessions.
- [ ] 2.3 Capture and restore ZLE draft text/cursor, including multiline and pasted commands; verify restoration does not submit or execute the draft and does not corrupt the user's widgets.
- [ ] 2.4 Implement serialized session lifecycle with visibility, Keep idle, Star, unread completion, and draft deadline state; verify a transition-table test suite covers the terminal-session-lifecycle scenarios.
- [ ] 2.5 Implement five-minute hidden draft grace with cancellation on return and Keep idle override; verify exact deadline boundaries and repeated hide/reopen cycles using an injected clock.
- [ ] 2.6 Implement archive activation guards and source-session archival before switching; verify running/Keep idle blocks, informational warning for used/draft sessions, direct empty-session replacement, and error recovery without losing the source session.
- [ ] 2.7 Implement Close without saving and app quit orchestration; verify star protection, discard without a recovery entry, normal quit snapshot behavior, and termination of all owned processes.

## 3. Durable transcripts and continuation

- [ ] 3.1 Add versioned SQLite metadata and per-session append-only transcript storage with user-only permissions; verify archive metadata, output, draft, and star survive app restart.
- [ ] 3.2 Add buffered chunk persistence, searchable text extraction, and bounded screen/scrollback checkpoints; verify a large training-style log does not require memory proportional to total output.
- [ ] 3.3 Implement offline historical-output restoration with clipboard operations, query replies, and other historical effects suppressed; verify control-sequence fixtures cannot send commands or side effects into a new shell.
- [ ] 3.4 Connect fresh-shell continuation to the saved directory and same logical session ID; verify the brew update -> archive -> reopen -> brew upgrade example, repeated extension, and saved-draft restoration.
- [ ] 3.5 Handle missing directories, neutral titles before any command, and last-command title updates; verify home-directory fallback notice, truncation/full-command hover, and drafts not replacing executed-command titles.
- [ ] 3.6 Add atomic archival, interrupted-session recovery, and retryable file cleanup; verify simulated write failure, full storage, and interruption never report a successful archive after losing output or automatically rerun commands.

## 4. Retention and deletion

- [ ] 4.1 Add seven-day archival expiry and star/unstar deadline transitions; verify old starred archives receive a fresh week on every unstarring and rearchived extensions receive a new archival deadline.
- [ ] 4.2 Add one consolidated nearest-deadline scheduler for expiry, recovery, and draft grace, with launch/wake reconciliation; verify hundreds of archives do not create per-archive repeating timers and overdue items are processed together.
- [ ] 4.3 Implement individual deletion, 30-minute recovery, restore, and immediate purge; verify restore preserves remaining ordinary retention, deadlines start at deletion, and expired recovery content cannot be restored.
- [ ] 4.4 Enforce starred protection transactionally across individual delete, bulk delete, and active Close without saving; verify stale UI state or simultaneous changes cannot delete a starred session.
- [ ] 4.5 Implement Delete all archives with Move to Recently deleted reset to off on each presentation; verify immediate purge by default, common recovery deadlines when enabled, and starred archives always spared.
- [ ] 4.6 Implement Recently deleted count/visibility and permanent Delete all for that section; verify collapsed actions work, the section disappears at zero, and automatic archive expiry bypasses recovery.

## 5. Menu bar popup and history

- [ ] 5.1 Build the anchored accessory-app popup and configurable global shortcut; verify icon/shortcut toggling, keyboard focus, outside dismissal, and absence of ordinary windows or a Dock entry.
- [ ] 5.2 Add Keep idle, Star, Close without saving, and working-directory controls; verify persistent per-session toggles, disabled starred discard, and that newly created sessions do not inherit Keep idle.
- [ ] 5.3 Add icon combinations and text status for running, success, failure, Keep idle, and unread completion; verify hidden completion remains unread through History browsing and acknowledges only when its terminal is opened.
- [ ] 5.4 Place Reopen last directly above History and implement equal-size terminal/history/detail routes; verify most-recent eligible ordering, Back behavior, blocked archive activation explanations, and empty states.
- [ ] 5.5 Add paginated history rows, search over commands and output, and archive details; verify a training metric can find its session and countdowns appear only in expanded details.
- [ ] 5.6 Add collapsed Recently deleted at the top of History with count and Delete all, archive restore/purge actions, and bulk-deletion recovery choice; verify the specified protections, visibility, and action scope in the native UI.
- [ ] 5.7 Add selected-output copy, complete-transcript copy, and text-file export for current and archived output; verify exported content includes earlier and continued output without requiring a running shell.

## 6. End-to-end and resource acceptance

- [ ] 6.1 Run end-to-end scenarios for idle archival, hidden active work, unread completion, Keep idle, draft timeout, archive switching, fresh-shell continuation, and explicit quit; record results against the five capability specs.
- [ ] 6.2 Exercise seven-day expiry, repeated unstarring, 30-minute restoration, protected stars, and both bulk-deletion modes with controlled time; verify database records and transcript files agree after cleanup and restart.
- [ ] 6.3 Profile idle CPU, wakeups, resident memory, and child processes with zero and hundreds of archives; verify no archive shells, continuous redraw, per-archive polling, or memory growth proportional to all stored output.
- [ ] 6.4 Profile hidden noisy output and repeated open/archive/reopen cycles; verify output remains complete, memory stays bounded, render resources are released, and retained-shell cost is reported separately.
- [ ] 6.5 Deliver local build/run documentation, recorded compatibility and resource measurements, and a packaged app; verify a clean build and repeat the primary menu bar workflow on the target Mac.
