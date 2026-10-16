## Why

There is no application or build configuration. Establish a runnable native shell so later terminal work can be checked in its actual host.

## What Changes

- A locally built accessory app opens an anchored placeholder popup from its icon or configurable shortcut, accepts focus, and dismisses on outside click.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **01 of 12**. Implement and archive prerequisites first: None; this is the first implementation change.

Completion demonstration: A locally built accessory app opens an anchored placeholder popup from its icon or configurable shortcut, accepts focus, and dismisses on outside click.

See [the series roadmap](../../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

- `menu-bar-interface`: Introduce the requirements scoped to this increment.

### Modified Capabilities

None.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
