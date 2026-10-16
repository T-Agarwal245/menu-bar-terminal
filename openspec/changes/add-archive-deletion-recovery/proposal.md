## Why

Permanent individual deletion offers no recovery, and archives cannot be managed in bulk. Add the complete protected deletion workflow.

## What Changes

- Individual delete offers 30-minute recovery, Recently deleted supports restore/purge, and bulk deletion defaults to permanent while sparing stars.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **11 of 13**. Implement and archive prerequisites first: `add-stars-and-archive-expiry`

Completion demonstration: Individual delete offers 30-minute recovery, Recently deleted supports restore/purge, and bulk deletion defaults to permanent while sparing stars.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `archive-retention`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
