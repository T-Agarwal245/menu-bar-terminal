## Why

Hidden drafts currently keep shells alive indefinitely, and archive switching can discard unfinished input after confirmation. Capture editable input so the app can release idle shells while preserving drafts, including drafts in fresh sessions with no completed commands.

## What Changes

- Keep reliably captured idle drafts live for five uninterrupted minutes hidden with Keep idle off; returning cancels the deadline. At expiry, durably save output, directory, draft text, and cursor before ending the shell.
- Create a History item for a draft-only session even when no command has completed. Untouched empty sessions remain ineligible.
- Restore archived drafts into a fresh prompt for editing without executing them.
- Preserve confirmed switching during active or uncertain work: retain only the last successfully saved completed-command state or previously retained history, excluding interrupted commands and partial/shutdown output.
- Save reliably captured idle drafts and cursor before archive switching, including draft-only sources. Keep idle governs automatic dismissal, not an explicit confirmed switch.
- Remove the explicit Archive session control; New session remains the sole explicit save-and-replace action with its existing confirmation and draft-discard behavior.
- Explicit session-shell exit cancels draft grace and follows immediate archive-before-replacement behavior; stale deadlines cannot affect the replacement.

## Dependencies and completion

Sequence: **09 of 13**. Prerequisite `automate-idle-session-lifecycle` is implemented and archived. Implementation and verification are complete. Archived on 20 October 2026 with all delta specs synchronized to the main specs.

Completion demonstration: a fresh draft-only session survives an early return, becomes a History item after five uninterrupted hidden minutes, and reopens with its text and cursor restored without execution. Confirmed switching preserves idle drafts or only completed state during active work.

See [the series roadmap](../../../../docs/planning/README.md) for ordering. Later roadmap features remain deferred.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Add draft capture, five-minute hidden grace, safe draft switching, and deadline cancellation while retaining confirmed active-work switching.
- `session-history`: Extend archive eligibility to reliably captured nonempty idle drafts, persist/restore draft text and cursor atomically with retained output, and remove the obsolete manual archive action.
- `menu-bar-interface`: Remove the separate Archive session control and explain idle-draft preservation during History switching.

## Impact

Implementation will affect additive zsh integration, session activity reporting, popup lifecycle and switching, durable transcript metadata, and focused verification. Existing archives must remain readable. Preserve user shell configuration and kitty files. See [verification evidence](../../../../docs/verification/preserve-drafts-and-grace-period.md) for implementation checks.
