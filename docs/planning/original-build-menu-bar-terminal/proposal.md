## Why

Quick-access terminals do not provide the desired menu bar popup, disposable shell lifecycle, and seamless continuation of saved output. Build a lightweight utility that keeps active work alive while hidden and releases idle shells without losing useful commands, output, or drafts.

## What Changes

- Add a native menu bar terminal popup, global shortcut, working-directory label, completion indicators, and per-session Keep idle and Star controls.
- Manage running, idle, hidden, completed-unread, and draft sessions independently of popup visibility; terminate owned terminal processes on app quit.
- Reopen archives as old output followed by a fresh zsh prompt in the saved directory; preserve the user's zsh configuration and unsubmitted drafts.
- Add one-click Reopen last above an in-place History screen, last-command titles, search, copy, export, and archive detail views.
- Add seven-day retention, permanent stars, reset-on-unstar deadlines, protected starred archives, recoverable manual deletion, and bulk deletion with optional recovery.
- Keep idle work event-driven, stop hidden rendering, stream logs to disk, and use shared deadline scheduling rather than a timer per archive.

## Capabilities

### New Capabilities

- `menu-bar-interface`: Popup layout, keyboard access, history navigation, labels, session actions, and status indications.
- `terminal-session-lifecycle`: Real zsh terminals, dismissal rules, command tracking, Keep idle, draft preservation, switching restrictions, and process shutdown.
- `session-history`: Persistent transcripts, fresh-shell continuation, titles, search, copy/export, and expanded archive details.
- `archive-retention`: Stars, expiry deadlines, protected deletion, Recently deleted, restore, immediate purge, and bulk archive deletion.
- `resource-management`: Event-driven background operation, bounded output memory, hidden rendering suspension, and consolidated deadline handling.

### Modified Capabilities

None. The project has no existing capability specifications or application code.

## Impact

Greenfield macOS application in this repository. Proposed dependencies are AppKit, an embedded SwiftTerm terminal component, zsh integration, and local SQLite/transcript storage. The app coexists with kitty and does not modify its configuration. No network service or independent persistent helper is required. Implementation includes lifecycle/storage tests, terminal integration tests, native UI checks, and measured idle resource profiling; this change itself creates planning artifacts only.
