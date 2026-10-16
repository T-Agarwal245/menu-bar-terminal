## 1. Implementation and verification

- [ ] 1.1 Create versioned SQLite metadata and per-session transcript files with user-only permissions; verify clean initialization and restart reads.
- [ ] 1.2 Stream raw output/events and searchable text incrementally; verify a large hidden log is complete on disk with bounded queue/display memory.
- [ ] 1.3 Persist styled chunks/checkpoints using the proven adapter format; verify incremental reload and complete transcript reconstruction.
- [ ] 1.4 Add durable archival commit and error handling; simulate failed/full storage and verify a still-live shell is retained with an error; for an already-exited shell retain transcript/recovery state and retry before replacement.
- [ ] 1.5 Add incremental recovery records and quit snapshots; verify interrupted work is readable after restart and no historical command runs; verify explicit exit immediately commits final output before starting a fresh session with new identity, preserving visibility and recovering from failed exit archival.
- [ ] 1.6 Add tombstones/retryable file cleanup; interrupt cleanup and verify database records and transcript files reconcile on restart.

- [ ] 1.7 Extend New session to save output before replacement; verify idle and confirmed-active replacement preserve complete output, canceled confirmation changes nothing, save failure retains live work, and final post-exit archival failure preserves retryable recovery state before a fresh shell starts.
