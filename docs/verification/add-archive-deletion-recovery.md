# Archive deletion recovery verification

This increment replaces individual permanent archive deletion with a 30-minute recovery window, adds Recently deleted controls, and separates ordinary-history and recovery bulk deletion.

## Storage, deadlines, and protection

`ArchiveRecoveryTests` covers migration from the actual version-4 schema without resetting existing expiry or stars; atomic deletion and restore rollback; paused remaining retention across restart; preservation of transcript, draft, identity, and archive timestamp; and ordinary/recovery expiry at the exact deadline. Expired ordinary archives never enter recovery, including through stale Delete actions or recoverable bulk deletion.

Bulk coverage verifies common recovery deadlines with individual remaining durations, protected active and starred sessions, unchanged existing recovery deadlines, and separate purge scopes. Permanent deletion records retryable snapshot cleanup and a removed identity so delayed saves and Star actions cannot recreate a purged entry. Saves queued before recoverable deletion cannot overwrite its recovery state. Existing cleanup-failure coverage now exercises explicit purge after recoverable deletion.

`RetentionLifecycleTests` verifies Restore during a real running command and an idle draft without replacing the shell or changing its content. It also checks stale archive activation, actual queued persistence captures, and overdue cleanup driven by the existing wake observer. The shared nearest-deadline service includes ordinary and recovery deadlines alongside draft grace; no per-item timer or periodic polling was added.

`RecoveryHistoryUITests` exercises the real native controls: collapsed count, restore and individual purge routing, collapsed Delete all, hidden-at-zero behavior, no recovery Star control, both bulk outcomes, cancellation, and recovery defaulting off on each presentation.

## Native app checks

Run `Scripts/check-popup.sh --recovery-only` in a graphical macOS login session. This uses an isolated temporary store, temporary shell startup configuration, and a controlled storage clock. User shell files are not modified. It checks:

- Delete moving an ordinary archive to the collapsed recovery section, the count, and no Star control after expansion.
- Restore returning the item to its original History order while preserving the live shell and typed draft.
- Bulk recovery choice and consequence labels, cancellation, default resetting, starred protection, and existing recovery entries remaining untouched by ordinary bulk deletion.
- Recovery-only Delete all, individual purge, common bulk deadlines, and wake cleanup removing overdue recovery entries.
- Popup visibility, dimensions, readable title space, and continued preservation of the live terminal.

Add `--capture-recovery` to save collapsed, expanded, and bulk-choice popup images under `/private/tmp/recovery-*.png`. `--retention-only` and `--history-only` check the predecessor controls and navigation.

## Build and validation

Run the Swift test command in README.md, the native checks above, `Scripts/build-app.sh`, and `openspec validate add-archive-deletion-recovery --strict`. Refresh the tracked graph with `GRAPHIFY_NO_BACKUP=1 graphify update .`.

## Recorded results

Verified on 20 October 2026 with the installed Swift toolchain and macOS SDK:

- Full automated suite: 73 tests passed, zero failures. The first run stopped in an existing process-ownership fixture while reading a daemon PID; a complete rerun passed without changing that test.
- After final layout adjustments, the three focused recovery UI and wake/scheduler tests passed again.
- Native recovery checks passed, including screenshot capture, readable archive titles, both bulk scopes, exact common recovery deadlines, popup dimensions/visibility, and live draft preservation. Screenshot rendering uses a bitmap context so capture does not create a focus window or dismiss the popup.
- Native Star/retention and History regression suites passed.
- The release app built successfully, was signed ad hoc, and passed strict signature verification at `build/Menu Bar Terminal.app`.
- Strict OpenSpec validation and whitespace checks passed. All five implementation tasks are complete. The change was archived on 20 October 2026, with its three added requirements synced into the main archive-retention spec.
- AST graph refresh completed. Graphify reported its existing partial parsing of two vendored SwiftTerm files, zero nodes for three JSON configuration files, and automatic community-label adjustments. These warnings do not affect the successful build or tests.
