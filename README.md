# Menu Bar Terminal

A native macOS menu bar utility with an interactive zsh terminal that keeps running while hidden.

## Build and run

Requires macOS **13.0 or newer** and an Xcode toolchain supporting **Swift 6.0 or newer**. SwiftTerm **1.20.0** is included locally with a small snapshot-access API addition; [dependency provenance](Vendor/SwiftTerm/PROVENANCE.md) records its exact upstream revision and license. No dependency download is required. This increment was built with Swift 6.4; older supported toolchains and macOS versions have not been runtime tested.

```sh
scripts/build-app.sh
open "build/Menu Bar Terminal.app"
```

The build creates an app bundle under `build/` and signs it ad hoc for local use. It does not install a login item or helper. Use `scripts/build-app.sh debug` for a debug bundle. Build scripts use SwiftPM’s default build system without build-tool plugins. The local package bundles shader source for SwiftTerm’s existing runtime fallback, so Apple’s optional Metal compiler is not required. The terminal uses the default Core Graphics renderer. Only run one copy at a time so copies do not compete for the global shortcut.

Click the terminal icon or press **Control–Option–Space** to open and focus the terminal. Clicking the icon again keeps it open. Click outside or invoke the shortcut again to hide it. **Escape goes to the terminal**, and there is no Close button. Shortcut dismissal returns focus to the previous app; outside clicks retain the clicked app's focus. The app has no Dock icon or ordinary window.

Choose **Change shortcut…**, then press a key with Control, Option, or Command. Escape cancels recording and returns focus to the terminal. A successful change is saved for the next launch. If registration fails, the popup explains the error and the previous working shortcut stays active. If the saved shortcut is occupied at launch, the icon remains usable. Conflicts outside macOS's hotkey registration system may not be discoverable.

Each session runs `/bin/zsh -i` in your home directory, preserving the inherited environment, `.zshenv`, `.zshrc`, aliases, prompts, and `ZDOTDIR`. A temporary startup shim restores your original `ZDOTDIR` before sourcing your `.zshenv` and `.zshrc`, then adds activity hooks after your interactive configuration. This is an interactive, non-login shell. No persistent zsh or kitty configuration changes are required.

Select text and use **Command–C** to copy; use **Command–V** to paste clipboard text, including Unicode and multiple lines. Native Edit menu actions route to the focused terminal and preserve bracketed-paste mode when the foreground program enables it. The terminal follows popup size changes. Hiding detaches the renderer while output continues draining into a buffer capped at 2,000 scrollback rows plus the screen. Completed commands automatically save a bounded colored snapshot to local storage; there are no periodic checkpoints. Reopening returns to the same shell. Exiting the session shell drains and durably archives final output before creating a fresh session without changing popup visibility. Failed archival keeps ended output available for Retry and delays replacement. Nested-shell exit and zsh's rejection of exit for live jobs keep the current session.

Shell activity appears below the terminal. Commands report their text, working directory, and exit result over a private local channel, separate from displayed output. Background and paused jobs, nested shells, and programs waiting for input count as running. Missing integration is shown as uncertain and retains the session. Process-exit notifications update known jobs without periodic scanning; one startup deadline detects missing integration. Terminal protocol replies do not count as user commands.

Choose **New session** to replace the current shell in the same popup. An empty, reliably idle prompt replaces immediately; running, background, suspended, input-waiting, uncertain work, and unsubmitted commands require confirmation. Cancel preserves the session and draft. Replacement keeps the popup open and focuses the fresh terminal; duplicate requests are ignored during shutdown. If the fresh shell cannot launch, the popup shows an error and **New session** retries. Unused fresh sessions are discarded without an archive. Confirming replacement during the first running command discards it and its partial output. For later active work, only the last successfully saved completed-command state or previously retained history is archived; interrupted work and shutdown output are excluded. Required save or disposal failures retain the live source for retry.

Use **Quit**, the application menu, or **Command–Q** to quit. Active, starting, or uncertain work requires confirmation; Cancel keeps it alive. Popup Quit and New session show confirmation inside the popup. Command–Q and application-menu Quit use a native dialog. Hiding the popup cancels a pending inline action. Reliably idle sessions quit without asking. Shutdown releases the terminal connection, allows a bounded hangup grace period, and reaps its shell asynchronously. It respects `disown`, `nohup`, and fully detached daemons rather than force-killing every historical descendant; programs still depending on the closed terminal may exit. Unrelated terminals are untouched. **Force Quit bypasses confirmation and cannot guarantee process cleanup.** Clicking outside dismisses the popup and applies the idle archival rules below.

## Local saves and recovery

Every command completion automatically saves the newest 2,000 rendered rows with colors, plus its directory, title, result, and timestamps, whether the terminal is visible or hidden. No periodic checkpoint, output-driven disk loop, or persistence polling runs. Hiding running work does not save or stop it. Hidden completion saves automatically and leaves the same shell alive. Dismissing a safely idle terminal saves and archives completed work, then retires its shell. The next terminal opening starts fresh. Reopening during saving cancels retirement; reopening after shutdown begins waits for a fresh shell. Keep idle retains the current shell on dismissal and resets for new sessions. Reliably captured idle drafts retain the shell for five uninterrupted minutes hidden, then save their text and cursor with the retained output before the shell ends. This also creates a History item for a fresh session with no completed commands. Returning to the terminal cancels the timeout; History browsing alone does not. Keep idle and active or uncertain work prevent automatic retirement. Unavailable draft capture keeps the shell alive.

**Star** protects the logical session and its saved output from automatic expiry and deletion. It is available in the terminal and on every History item, persists across restarts and reopening, and applies to queued saves. It does not keep a shell alive or create an empty History item. Explicit shell exit still archives starred work and starts a replacement with Star and Keep idle off. Star/unstar leaves History order unchanged; rearchiving moves the item to the top.

Unstarred archives expire permanently after **168 elapsed hours**. Unstarring starts a full new period; rearchiving an unstarred session also starts a new period. Existing eligible unstarred archives receive a full period when the retention migration first runs, exactly once. Accepted archive activation protects the target before the source changes and throughout live use. One scheduler handles the nearest draft or archive deadline, processes all overdue items together on launch or wake, and reconciles before History. Expiry has no recovery entry.

The terminal's **More…** menu offers **Close without saving** for unstarred sessions. This terminates owned work and removes the entire logical transcript, including output retained before reopening, while keeping the popup open with a fresh session. History offers clearly labeled **Delete permanently** for individual unstarred archives. Both actions recheck current protection; starred items cannot be deleted. Interrupted physical file cleanup is retried without returning removed items to History. Deletion recovery and bulk actions remain later increments. See [retention verification](docs/verification/add-stars-and-archive-expiry.md).

Normal quit during active work warns that the command will be terminated and its unsaved output lost. Cancel leaves it running. Confirmed quit preserves only the last completed-command save, excluding interrupted and shutdown output. Crash, Force Quit, or power loss recovers that same last successful save; an interrupted completion write may leave the previous complete generation. No old command or process is restarted. Orderly shutdown still provides process cleanup that abrupt termination cannot guarantee.

SQLite metadata and versioned colored snapshot files live in `~/Library/Application Support/MenuBarTerminal/` with user-only permissions. Startup storage access recovers eligible completed work as shell-free history, discards unused checkpoints, and reconciles interrupted file cleanup. A shared native error popup offers Retry or Dismiss for failed completion or quit saves, even while the terminal is hidden. A failed dismissal instead defaults to Cancel dismissal and enable Keep idle, leaving the terminal hidden. When a stable checkpoint exists, Use last stable save archives that version before retirement. Discard is always available: it abandons unsaved content and preserves an existing stable checkpoint for recovery, or retires without an archive when no checkpoint exists. Fallback archival failure repeats the same choices. The menu bar shows running or unread success/failure status together with Keep idle, and the popup includes text status and the working directory. Only opening the terminal acknowledges unread completion. Failed required quit saves cancel shutdown; retry saving, then request quit again. Use History to browse these records and Reopen last to continue the newest archive. See [persistence verification](docs/verification/persist-session-transcripts.md) for durability and failure checks.

Choose **New session** to archive completed work and start a fresh shell; unfinished input or active work requires confirmation as described above. **History** shows a scrollable list in the same popup; **Back** returns to the live shell with its draft intact. **Reopen last**, immediately above History, opens the most recently archived item and is disabled when there are no archives. Titles use executed commands, with the full command available on hover.

Opening an archive first validates its saved output. Missing or damaged targets leave the current shell untouched. Switching away from active work or unsubmitted input asks for confirmation. Cancel preserves it. For running or uncertain work, confirmed switching archives only the last completed-command save or previously retained history, discards interrupted work and shutdown output, and stops the old shell before opening the selected archive. For a reliably idle draft, switching saves its text and cursor with the output and directory, even when no command has completed. The warning explains that preservation; Keep idle does not block an explicit switch. Failed idle draft capture retains the source and blocks switching. If the first command is still running, the warning explains that no source archive will be created. Save failures preserve the source for retry.

Reopened colored output appears above a fresh zsh prompt in one continuous terminal. The shell starts in the saved directory, falling back to home with a notice if it is unavailable. Further commands extend the same logical item; archiving replaces it and moves it to the top, retaining only the newest 2,000 rows. Archiving again without another command preserves its saved title and output. Untouched fresh sessions without completed commands never create empty archives. A reliably captured nonempty idle draft qualifies for a History item through the five-minute timeout or archive switching; reopening restores editable text and cursor into a fresh prompt without executing it. Drafts do not replace executed-command titles. A command that completes without printing anything still qualifies; a first command that is still running does not, even if it has printed partial output. A fresh-shell startup failure leaves the retained output and archives intact; **Retry shell** retries without copying the old output again. See [history verification](docs/verification/add-history-and-session-reopening.md) and [draft verification](docs/verification/preserve-drafts-and-grace-period.md).

## Verification

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh
scripts/check-popup.sh --persistence-only
scripts/check-popup.sh --history-only
scripts/check-popup.sh --eligibility-only
scripts/check-popup.sh --drafts-only
scripts/check-popup.sh --retention-only
```

The second command requires a graphical macOS login session. It packages checks as an accessory app and launches through Launch Services. Checks cover native shortcut registration, popup focus and dismissal, terminal Escape, shortcut-recording cancellation, selection/copy, resize, shell replacement, hidden verbose output, and bounded scrollback. PTY tests exercise startup fixtures, custom and redirected `ZDOTDIR`, aliases, nested/rejected exit, output draining, and repeated shutdown. New session checks are recorded in [new session verification](docs/verification/add-new-session-action.md). Job/activity and quit checks are recorded in [shell activity verification](docs/verification/track-shell-jobs-and-ownership.md). See [terminal verification](docs/verification/embed-interactive-terminal.md) and the earlier [popup foundation report](docs/verification/create-menu-bar-popup.md).

The saved-output proof is available through `scripts/check-popup.sh --transcript-only` (add `--pause-for-visual-check` for a 30-second inspection). It restores a real saved `ls` listing directly above a fresh prompt in one continuous terminal, with shared scrolling and selection and no saved/live pane labels. Saved output includes only the newest 2,000 rendered rows; wide output wraps and reflows normally. The preview is a fresh shell, so it does not resume old commands or processes. Production storage and History use this snapshot format. See [transcript compatibility and measurements](docs/verification/prove-transcript-continuation.md).

For a read-only idle sample:

```sh
xcrun clang scripts/measure-idle.c -o .build/measure-idle
.build/measure-idle APP_PID 10 3
```

## Planned increments

See the [implementation roadmap](docs/planning/README.md) and [Kanban board](docs/planning/KANBAN.md). Implement changes in dependency order.
