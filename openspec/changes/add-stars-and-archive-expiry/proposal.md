## Why

Archives currently accumulate without a retention policy. Add explicit protection and deadlines before enabling deletion recovery or bulk actions.

## What Changes

- Unstarred archives expire after seven days, stars persist and protect deletion, and unstar resets a full week.
- Explicit session-shell exit archives immediately even when starred or Keep idle is enabled; the archive keeps its star and replacement uses default flags.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **10 of 13**. Implement and archive prerequisites first: `preserve-drafts-and-grace-period`

Completion demonstration: Unstarred archives expire after seven days, stars persist and protect deletion, and unstar resets a full week.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

- `archive-retention`: Introduce the requirements scoped to this increment.

### Modified Capabilities

- `menu-bar-interface`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `resource-management`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `session-history`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
