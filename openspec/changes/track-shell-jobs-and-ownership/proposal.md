## Why

Automatic disposal cannot safely depend on visible output or a prompt. Establish trustworthy job state and ownership before lifecycle automation.

## What Changes

- Commands, exit results, directories, and uncertain job state are observable, and quit stops verified owned descendants without touching unrelated terminals.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **03 of 12**. Implement and archive prerequisites first: `embed-interactive-terminal`

Completion demonstration: Commands, exit results, directories, and uncertain job state are observable, and quit stops verified owned descendants without touching unrelated terminals.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
