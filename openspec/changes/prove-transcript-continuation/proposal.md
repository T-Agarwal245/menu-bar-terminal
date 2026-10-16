## Why

The planned history experience depends on terminal-adapter behavior that has not been demonstrated. Resolve this risk before building durable history around it.

## What Changes

- A reproducible adapter harness shows styled historical chunks and a fresh interactive prompt in one scrollable surface, including large-history selection and safe controls.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **04 of 12**. Implement and archive prerequisites first: `track-shell-jobs-and-ownership`

Completion demonstration: A reproducible adapter harness shows styled historical chunks and a fresh interactive prompt in one scrollable surface, including large-history selection and safe controls.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

- `session-history`: Introduce the requirements scoped to this increment.

### Modified Capabilities

None.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
