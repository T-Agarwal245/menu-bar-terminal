# Stars and archive expiry verification

This increment adds persistent Star controls to the terminal and every History item, fixed 168-hour archive retention, protected activation, individual permanent deletion, and Close without saving. Recently deleted and bulk deletion remain later increments.

## Storage and lifecycle checks

`ArchiveRetentionTests`, `RetentionLifecycleTests`, and `DeadlineSchedulerTests` cover:

- A fixed 604800-second duration, old-archive unstar, repeated resets, unchanged ordering timestamps, rearchival ordering, and restart persistence.
- A versioned, atomic migration giving existing unstarred archives a full period exactly once while preserving starred archives without expiry.
- Star applied before a first snapshot and between actual queued persistence captures; stale transcript metadata cannot clear current protection or restore a removed Star.
- Transactional protection for manual deletion, active discard, and expiry, including failed Star commits and stale History actions.
- Activation immediately before expiry, all matching overdue deadlines, release after failed switching, an already removed target leaving its source intact, and running reopened content excluded from expiry.
- Durable activation records: interrupted live content is recovered with a fresh retention period instead of being removed under its former archive deadline.
- Metadata and garbage-file cleanup committed together, interruption before commit preserving the old item, and failed physical deletion retried after restart without resurrecting History entries.
- A batch of 201 archives sharing an expiry, with one nearest-deadline scheduler and no per-item timers or polling. Empty starred sessions create no History items.
- Starred explicit exit overriding Keep idle, preserving archive protection and resetting replacement flags; resumed active discard removes the full logical item; normal quit retains the completed checkpoint and excludes partial running output.

The original transcript store tests now include store-assigned expiry metadata in round-trip expectations. Existing draft, idle, shell activity, PTY, and shortcut suites remain regression coverage.

## Native app checks

Run `scripts/check-popup.sh --retention-only` in a graphical macOS login session. The test uses an isolated temporary store and verifies actual terminal and History Star controls, disabled starred deletion and overflow discard, preserved archive order, expiry assignment on unstar, explicit exit and reopened Star state, resumed running discard, and unchanged popup visibility/dimensions. Run `--history-only` and `--drafts-only` for navigation and grace-period regressions.

## Build and validation

Run the full Swift test suite with the local cache options documented in README.md. `scripts/build-app.sh` creates and verifies an ad hoc signed release app. `openspec validate add-stars-and-archive-expiry --strict` validates the planning contract. The project graph is refreshed with `GRAPHIFY_NO_BACKUP=1 graphify update .`.

## Recorded results

Verified on 20 October 2026 with Swift 6.4 and the installed macOS SDK:

- Full automated suite: 62 tests passed, zero failures. After the final menu adjustment, all 15 retention, lifecycle, and scheduler tests passed again.
- Native retention suite: passed all controls and lifecycle checks, including dispatch through the overflow menu with popup dismissal monitoring suspended during menu tracking.
- Native History and draft regression suites: passed, including draft restoration and source-preservation failures.
- Final release app: built, ad hoc signed, and strict signature verification passed.
- Strict OpenSpec validation and whitespace checks passed.
- AST graph refresh completed. Graphify reported partial parsing of two vendored SwiftTerm files and zero nodes for three JSON configuration files; these warnings did not affect compilation or test results.
