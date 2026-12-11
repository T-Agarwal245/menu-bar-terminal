## Why

Basic history can reopen work but cannot find text inside output or provide retained output export. Add discovery and detail tools on the established storage model.

## What Changes

- Indexed fuzzy search finds eligible archives from retained commands/output using exact, prefix, abbreviation, and typo matching. Results rank by relevance with recency as a tie-breaker, show highlighted matching snippets beneath command titles, and load in internal batches behind one continuous list.
- A separate Details action inspects retained colored output and retention within the same popup; Back restores History state, and inspection temporarily protects against expiry without extending its deadline.
- Selected output and all retained output can be copied or exported without reopening archives. Live export captures current retained output, including running-command partial output, without interrupting work.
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

Implementation extends the existing native macOS app, SQLite transcript storage, and History interface, with corresponding tests and build/run documentation. Earlier capabilities are implemented and represented in the durable main specs, including the archived deletion-recovery prerequisite. Reconcile this change's deltas with those main specs and the current source before applying them. Preserve kitty and user shell configuration.
