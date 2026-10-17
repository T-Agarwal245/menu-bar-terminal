## Why

Users need a visible way to start fresh without quitting the app or knowing to type exit. Add it immediately after reliable activity tracking and terminal shutdown semantics are established.

## What Changes

- Add a New session button that replaces the current session in the same popup.
- Replace safely idle sessions immediately; ask before stopping active or uncertain work, including programs waiting for input.
- Preserve the session on cancellation and respect explicit detachment during replacement.
- Before storage exists, make no archival claim. The later transcript persistence change must save output before New session replaces a session.

## Dependencies and completion

Sequence: **04 of 13**. Implement and archive `track-shell-jobs-and-ownership` first. `prove-transcript-continuation` follows this change.

Completion demonstration: New session opens a fresh shell without restarting the app; active work requires confirmation, cancellation preserves it, and outside-click hiding never invokes replacement.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Explicit replacement with safe activity-aware confirmation.
- `menu-bar-interface`: Visible New session action in the terminal popup.

## Impact

Touches popup controls, the session owner, and lifecycle/UI verification. No parallel live-session switching, durable storage, or automatic idle disposal is introduced. The persistence increment owns adding save-before-replacement.
