# Event-driven transcript persistence

Persistence uses SQLite metadata and versioned colored snapshot files in the user's Application Support/MenuBarTerminal directory. Both metadata and snapshot files have user-only permissions. The codec preserves resolved 16-bit RGB, row extents, soft/hard wraps and continuation boundaries from the archived rendering proof. Stored snapshots are output-only data, never terminal-parser input.

## Save contract

- Each command completion captures a bounded immutable tail and consistent completed-command metadata, including when hidden. A private FIFO carries metadata; a matching private in-stream boundary orders capture before subsequent command output. Rapid pasted commands are covered by a core test. Background-job exit also captures final available output when the shell is at its prompt, without polling.
- Hiding running work does not capture or save. Idle hiding ensures completed output is saved but retains the shell in this increment; automatic idle archival and status icons belong to the later lifecycle change.
- A serial worker performs encoding, writes and durability flushes away from the UI. It retains at most one in-flight snapshot and the newest pending snapshot, coalescing obsolete pending tails within the 2,000-row retention contract.
- Quit warns before terminating active work. Cancel leaves work unchanged. Confirmed quit resolves completed-command writes, excludes interrupted/shutdown output, and stops the shell without entering explicit-exit replacement. Input and competing destructive transitions are blocked during a committed shutdown/replacement. An event-driven output barrier has a single bounded failure deadline, not repeated polling.
- Explicit exit and New session save before replacement, with final drain and durable archive commit before launching fresh. Failed live pre-saves retain the shell; failed final saves retain ended output for Retry and delay replacement.
- Completion, idle-hide and quit failures share a native Retry/Dismiss popup, including while hidden. Required quit-save failure cancels shutdown. Dismiss leaves unsaved bounded output available; Retry saves it, after which quit can be requested again.

## Durability and recovery

A new privately created snapshot is fully flushed, and its directory entry synchronized, before a SQLite FULL-synchronous transaction publishes its filename and metadata. SQLite fullfsync is enabled. Existing durable content is not overwritten in place. Superseded filenames become transactional tombstones; successful cleanup removes them, and restart reconciles tombstones and orphan files. Known failed writes remove unpublished files when possible. Unsupported future database/codec versions are rejected.

On first storage access after launch, interrupted live entries become shell-free archive records. Abrupt-process fixtures terminate without app shutdown or deinit save paths, both idle and during a second command: recovery preserves completed work and excludes the running command. No old process is restarted. Actual physical power loss is not simulated; if termination interrupts a completion write, recovery may contain the previous complete generation. Force Quit/crash cannot promise orderly process cleanup.

History browsing/reopening remains the next increment. Saved records and the restoration boundary are exercised by the native harness without adding premature history UI.

## Reproduction

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh --persistence-only
scripts/check-popup.sh
scripts/check-popup.sh --transcript-only
scripts/build-app.sh debug
```

Native suites require desktop access. The persistence harness uses disposable storage and covers automatic visible/hidden completion, no write on running hide, cancellation/approval of quit, restart recovery, disk-full errors, the production hidden error popup, retry, replacement failure before/after shutdown, explicit exit archival failure, a 2,500-row hidden log, retained searchable text, no hidden rendering batches, disk-codec restoration, and abrupt idle/mid-command process termination. Storage unit tests cover restart reads, private permissions, atomic failed writes, interrupted cleanup, bounded snapshots, colors, and codec-version rejection. Idle CPU/resource observations from the preceding proof remain in prove-transcript-continuation.md; no new numeric idle-efficiency claim is made here.

## Final acceptance

On 19 October 2026, all 19 core/storage tests passed with zero failures. The full native popup regression suite, persistence/recovery suite, and transcript-restoration suite passed in the desktop session. The reopening checks cover native clipboard paste before and after hiding and shell replacement; activation completion now reestablishes the popup's key window and terminal focus. All native controller fixtures use disposable storage.

The debug app bundle was rebuilt and passed deep strict code-signature verification. Strict OpenSpec validation and diff whitespace checks passed. All seven implementation tasks are complete. On 19 October 2026, the requirements were synced into the main specs and the change was archived as `2026-10-19-persist-session-transcripts`. The AST knowledge graph was refreshed without API use; existing partial-parse warnings remain for two vendored SwiftTerm files and three non-code JSON files produce no graph nodes.
