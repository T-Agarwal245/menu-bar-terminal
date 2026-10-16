## Why

Conservative draft retention keeps shells alive indefinitely. Capture editable input so unfinished commands can be saved and restored safely.

## What Changes

- Hidden drafts retain the shell for five minutes, then archive text/cursor; reopening restores editable input without executing it.
- Explicit session-shell exit bypasses draft grace, cancels its pending deadline, and immediately archives before replacement.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **08 of 12**. Implement and archive prerequisites first: `automate-idle-session-lifecycle`

Completion demonstration: Hidden drafts retain the shell for five minutes, then archive text/cursor; reopening restores editable input without executing it.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
