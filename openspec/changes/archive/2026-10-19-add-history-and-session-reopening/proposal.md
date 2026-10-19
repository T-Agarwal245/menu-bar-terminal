## Why

Durable output is useful only if it can be found and continued. Deliver the core archive-to-fresh-shell workflow before automatic dismissal rules.

## What Changes

- A history list and Reopen last show retained colored output directly above a fresh prompt in one continuous terminal in its saved directory (home fallback), replacing the same logical history entry on rearchival with updated title, time, and applicable expiry.
- History has no pagination and is ordered by archive time, newest first; the 2,000-row limit applies to each transcript. Rearchival replaces the original archive and moves the updated item to the top.
- Load and validate a selected archive before changing the current session. Confirm before discarding drafts or stopping active work; active-work replacement retains only the last successfully saved completed-command state.
- Apply one archive eligibility rule across New session, archive activation, manual archival, shell exit, quit, and recovery: never create an empty archive. A fresh session with no completed command is discarded when retired, including while its first command is running and has produced partial output. Preserve previously retained history when continuing a reopened archive.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **07 of 13**. Implement and archive prerequisites first: `persist-session-transcripts`

Completion demonstration: A history list and Reopen last show retained colored output directly above a fresh prompt in one continuous terminal in its saved directory (home fallback), replacing the same logical history entry on rearchival with updated title, time, and applicable expiry.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `menu-bar-interface`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `session-history`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
