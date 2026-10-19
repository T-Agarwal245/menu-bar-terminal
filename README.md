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

Choose **New session** to replace the current shell in the same popup. An empty, reliably idle prompt replaces immediately; running, background, suspended, input-waiting, uncertain work, and unsubmitted commands require confirmation. Cancel preserves the session and draft. Replacement keeps the popup open and focuses the fresh terminal; duplicate requests are ignored during shutdown. If the fresh shell cannot launch, the popup shows an error and **New session** retries. Output is saved before replacement; confirmed active replacement drains and saves final output before starting fresh. Save failure retains a live shell, or retains ended output for retry if shutdown already finished.

Use **Quit**, the application menu, or **Command–Q** to quit. Active, starting, or uncertain work requires confirmation; Cancel keeps it alive. Popup Quit and New session show confirmation inside the popup. Command–Q and application-menu Quit use a native dialog. Hiding the popup cancels a pending inline action. Reliably idle sessions quit without asking. Shutdown releases the terminal connection, allows a bounded hangup grace period, and reaps its shell asynchronously. It respects `disown`, `nohup`, and fully detached daemons rather than force-killing every historical descendant; programs still depending on the closed terminal may exit. Unrelated terminals are untouched. **Force Quit bypasses confirmation and cannot guarantee process cleanup.** Clicking outside only hides the popup. Automatic idle disposal and history navigation remain later increments.

## Local saves and recovery

Every command completion automatically saves the newest 2,000 rendered rows with colors, plus its directory, title, result, and timestamps, whether the terminal is visible or hidden. No periodic checkpoint, output-driven disk loop, or persistence polling runs. Hiding running work does not save or stop it. Hidden completion saves automatically and leaves the same shell alive. Idle hiding saves without yet disposing of the shell; automatic idle archival belongs to a later increment.

Normal quit during active work warns that the command will be terminated and its unsaved output lost. Cancel leaves it running. Confirmed quit preserves only the last completed-command save, excluding interrupted and shutdown output. Crash, Force Quit, or power loss recovers that same last successful save; an interrupted completion write may leave the previous complete generation. No old command or process is restarted. Orderly shutdown still provides process cleanup that abrupt termination cannot guarantee.

SQLite metadata and versioned colored snapshot files live in `~/Library/Application Support/MenuBarTerminal/` with user-only permissions. Startup storage access converts interrupted live entries to shell-free history records and reconciles interrupted file cleanup. A shared native error popup offers Retry or Dismiss for failed completion, idle-hide, or quit saves, even while the terminal is hidden. Failed required quit saves cancel shutdown; retry saving, then request quit again. History browsing and reopening these stored records arrive in the next increment. See [persistence verification](docs/verification/persist-session-transcripts.md) for durability and failure checks.

## Verification

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh
scripts/check-popup.sh --persistence-only
```

The second command requires a graphical macOS login session. It packages checks as an accessory app and launches through Launch Services. Checks cover native shortcut registration, popup focus and dismissal, terminal Escape, shortcut-recording cancellation, selection/copy, resize, shell replacement, hidden verbose output, and bounded scrollback. PTY tests exercise startup fixtures, custom and redirected `ZDOTDIR`, aliases, nested/rejected exit, output draining, and repeated shutdown. New session checks are recorded in [new session verification](docs/verification/add-new-session-action.md). Job/activity and quit checks are recorded in [shell activity verification](docs/verification/track-shell-jobs-and-ownership.md). See [terminal verification](docs/verification/embed-interactive-terminal.md) and the earlier [popup foundation report](docs/verification/create-menu-bar-popup.md).

The saved-output proof is available through `scripts/check-popup.sh --transcript-only` (add `--pause-for-visual-check` for a 30-second inspection). It restores a real saved `ls` listing directly above a fresh prompt in one continuous terminal, with shared scrolling and selection and no saved/live pane labels. Saved output includes only the newest 2,000 rendered rows; wide output wraps and reflows normally. The preview is a fresh shell, so it does not resume old commands or processes. Production storage now uses this snapshot format; history navigation remains a later increment. See [transcript compatibility and measurements](docs/verification/prove-transcript-continuation.md).

For a read-only idle sample:

```sh
xcrun clang scripts/measure-idle.c -o .build/measure-idle
.build/measure-idle APP_PID 10 3
```

## Planned increments

See the [implementation roadmap](docs/planning/README.md) and [Kanban board](docs/planning/KANBAN.md). Implement changes in dependency order.
