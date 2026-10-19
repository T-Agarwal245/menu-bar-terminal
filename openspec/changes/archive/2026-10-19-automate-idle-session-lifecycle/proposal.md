## Why

Explicit exit already archives sessions, but dismissal does not yet dispose of idle shells and hidden shell state is not visible. Automate safe disposal now that activity and durable saving exist.

## What Changes

- Safely idle work archives on dismissal, active work survives, Keep idle retains sessions, and hidden completion stays unread until its terminal is opened.
- Explicit session-shell exit remains an immediate archive-and-replace operation, overriding Keep idle and ordinary dismissal retention.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **08 of 13**. Implement and archive prerequisites first: `add-history-and-session-reopening`

Completion demonstration: Safely idle work archives on dismissal, active work survives, Keep idle retains sessions, and hidden completion stays unread until its terminal is opened.

See [the series roadmap](../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `menu-bar-interface`: Extend the capability supplied by earlier changes with the requirements in this delta.
- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Implementation affects the native macOS app, session lifecycle and persistence, shell input indication, tests, and verification documentation. Activity tracking, durable completed-command checkpoints, and archive reopening are supplied by the implemented predecessors. Preserve kitty and user shell configuration. Draft capture and the five-minute grace period remain in the following change.
