## Why

Archives currently accumulate without a retention policy. Add explicit protection and deadlines before enabling deletion recovery or bulk actions.

## What Changes

- Unstarred archives expire after 168 elapsed hours; existing archives receive a full period when the retention migration first runs.
- Persistent Star toggles in the terminal and on each History item immediately protect the logical session, including queued saves; unstar starts a fresh 168-hour period without changing History order.
- Accepted archive activation immediately protects its target from expiry; rearchiving moves the item to the top and resets unstarred retention.
- Use one scheduler for the nearest draft or archive deadline, process all overdue items together, and retry interrupted file cleanup. Star alone never creates an empty archive.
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

This change remains unimplemented. The native macOS app, SQLite transcript storage, durable main specs, and prerequisite draft lifecycle are present; preserve-drafts-and-grace-period is implemented and archived. Implementation will extend the existing storage, lifecycle, History UI, and verification. Reuse the existing starred/deadline columns and retryable file cleanup, and consolidate the adapter-owned draft timer with archive scheduling. Preserve kitty and user shell configuration.
