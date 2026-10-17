## Why

Working sessions currently have no durable record. Add bounded, failure-aware storage before any automatic shell disposal.

## What Changes

- The newest 2,000 colored output rows, directory, result, last-command title, and recovery metadata survive restart; failed archival retains the live session.
- Explicit session-shell exit immediately archives the ended session before starting a fresh session, independent of visibility or retention flags; failed saves preserve ended output for retry.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

- Extend New session with durable save-before-replacement, including confirmation for active work and retryable storage failures.

## Dependencies and completion

Sequence: **06 of 13**. Implement and archive prerequisites first: `prove-transcript-continuation`

Completion demonstration: The newest 2,000 colored output rows, directory, result, last-command title, and recovery metadata survive restart; failed archival retains the live session.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Save output before New session replacement and retain retryable recovery on archival failure.

- `resource-management`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `session-history`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
