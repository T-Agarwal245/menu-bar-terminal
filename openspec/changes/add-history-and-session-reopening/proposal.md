## Why

Durable output is useful only if it can be found and continued. Deliver the core archive-to-fresh-shell workflow before automatic dismissal rules.

## What Changes

- A paginated history list and Reopen last reopen saved output above a fresh prompt in its directory, extending the same logical session.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **06 of 12**. Implement and archive prerequisites first: `persist-session-transcripts`

Completion demonstration: A paginated history list and Reopen last reopen saved output above a fresh prompt in its directory, extending the same logical session.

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
