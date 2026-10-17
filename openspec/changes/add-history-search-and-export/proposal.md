## Why

Basic history can reopen work but cannot find text inside output or provide retained output export. Add discovery and detail tools on the established storage model.

## What Changes

- Retained command/output searches find eligible archives; same-size details show retention, and selected or all retained output can be copied or exported without a shell.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **12 of 13**. Implement and archive prerequisites first: `add-archive-deletion-recovery`

Completion demonstration: Retained command/output searches find eligible archives; same-size details show retention, and selected or all retained output can be copied or exported without a shell.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `menu-bar-interface`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `resource-management`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `session-history`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Planning only at present. Implementation affects the local native macOS app, tests, and build/run documentation. The repository currently has no application code or durable main specs; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
