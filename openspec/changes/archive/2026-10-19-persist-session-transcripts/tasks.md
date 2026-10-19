## 1. Implementation and verification

- [x] 1.1 Create versioned SQLite metadata and per-session transcript files with user-only permissions; verify clean initialization and restart reads.
- [x] 1.2 Save bounded snapshots and retained searchable text on each command completion, visible or hidden; verify large hidden output produces no periodic/output-driven/hide-triggered writes while running, then saves automatically on completion with bounded queues and no stale index text.
- [x] 1.3 Persist colored rendered-row snapshots using the proven adapter format; verify restart restores retained text/colors and normal terminal screen behavior without historical effects or a truncation notice.
- [x] 1.4 Add durable archival commit and error handling; simulate failed/full storage and verify a still-live shell is retained with an error; for an already-exited shell retain transcript/recovery state and retry before replacement.
- [x] 1.5 Keep completed-command snapshots independent of subsequent running output; verify idle recovery, cancel/confirm quit during a command, crash/Force Quit recovery equivalence, exclusion of interrupted/shutdown output, pending completion writes, and atomic recovery after an interrupted write. Verify shared visible error popups for hidden completion, idle-hide, and quit save failures. Verify explicit exit still commits final output before replacement and remains separate from quit shutdown.
- [x] 1.6 Add tombstones/retryable file cleanup; interrupt cleanup and verify database records and transcript files reconcile on restart.

- [x] 1.7 Extend New session to save output before replacement; verify idle and confirmed-active replacement preserve the retained colored output, canceled confirmation changes nothing, save failure retains live work, and final post-exit archival failure preserves retryable recovery state before a fresh shell starts.
