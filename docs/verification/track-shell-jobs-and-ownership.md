# Shell activity and quit verification

Verified on the local macOS development host on 2026-10-16. This change follows the archived interactive-terminal increment; the New session control remains the next separate change.

## Behavior

- Additive zsh preexec/precmd hooks report command text, exit result, working directory, and shell jobs through a private FIFO in a user-only temporary directory. Existing hooks retain their order and original exit status. No terminal-byte prompt guessing or persistent user configuration edits are used.
- Starting, idle, running, and uncertain activity are exposed in the popup. Input immediately invalidates stale idle state; terminal protocol responses do not. A command waiting for input, nested shell, exec replacement, background job, or suspended job prevents disposable-idle classification.
- Known background jobs use process-exit notifications and PID/start-time identities. Snapshots are taken at shell events and quit decisions; there is no periodic process-name or system-wide scan. A one-shot startup deadline explains missing integration. No numeric CPU/memory budget or measurement is claimed here.
- Outside-click dismissal retains the shell and work. Normal Quit, Cmd-Q, and popup Quit share one confirmation gate. Cancel preserves work; reliable idle quit needs no confirmation. Duplicate requests cannot create competing dialogs. Approval is tied to the session identity.
- Shutdown releases PTY sources before waiting for child exit, allows a 300 ms graceful shell-exit interval before escalating against the verified session shell, and reaps asynchronously. The application waits for that completion without blocking the UI queue. Recorded stopped jobs are revalidated against kernel state and session membership; hangup/continue and a revalidated hangup retry handle jobs paused before exec. Historical descendants are never recursively force-killed.
- Disowned independent work, nohup-protected jobs (including a paused fixture), and a double-forked daemon survive. Unrelated work survives. Detached fixtures redirect standard streams and are explicitly cleaned up after assertions. This is not a promise that a process still dependent on terminal I/O will survive terminal closure.
- Force Quit can bypass every application callback and cannot guarantee confirmation, archival, or complete process cleanup. No watchdog/helper is installed.

## Automated evidence

All **12 Swift tests passed**, and the native app-bundle checks completed successfully. Run the commands documented in README.md:

- The Swift test suite exercises startup configuration, original hooks/status, builtins, silent/failing commands, working directories, a transition table, background completion, paused jobs, input waits, missing hooks/integration, nested shells, exec, pipelines, shutdown/reaping, detached/protected survival, and an unrelated process.
- `scripts/check-popup.sh` packages and launches a native accessory app. It checks all three Quit routes with hidden input-waiting work, cancellation, repeated requests, the actual production dialog and its Cancel button for both hidden and visible popups, compositor-level confirmation that the dialog appears in front of the terminal, restoration of popup level on cancellation, idle quit, approved async shutdown, starting-state confirmation, and existing focus/clipboard/resize/hidden-output/shell-replacement behavior.

## Regressions resolved

Native checks exposed a synchronous reaping deadlock while PTY duplicates were still open. PTY teardown and asynchronous reaping now precede application termination completion. A paused-startup test exposed both zsh's signal-qualified suspended status and a pre-exec signal-disposition race; classification preserves those states and cleanup retries hangup after resumption while respecting explicit hangup protection.

## Limits

This does not add durable transcript storage, automatic idle archival, draft capture, or the New session button. These remain separate ordered changes. It does not instrument remote machines or guarantee cleanup after Force Quit. Knowledge-graph refresh uses AST extraction only; JSON configuration files may report zero graph nodes, and community names can require later relabeling.

## Quit dialog ordering regression

A visible NSPopover can sit above the level AppKit assigns an app-modal alert. During confirmation the popup is temporarily lowered, outside-click dismissal monitors are suspended, and cancellation restores its original level and terminal focus. Native checks compare the actual on-screen window order rather than only checking whether the dialog exists.
