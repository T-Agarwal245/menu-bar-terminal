## 1. Implementation and verification

- [ ] 1.1 Add persistent Star toggles and archive star metadata; verify restart, resumed-session protection, and distinct Keep idle behavior; verify exit immediately archives starred/Keep idle sessions, preserves archive Star/expiry rules, and resets flags on replacement.
- [ ] 1.2 Implement seven-day expiry and repeated-unstar resets; use a controlled clock to verify initial archive, rearchive, old star, and repeated unstar deadlines.
- [ ] 1.3 Extend the shared nearest-deadline service to indexed archive expiry; verify launch/wake catch-up and hundreds of archives without per-item polling.
- [ ] 1.4 Add overflow Close without saving and temporary permanent individual archive delete; verify starred actions are disabled and transactionally protected against stale state.
- [ ] 1.5 Verify active discard terminates owned work and removes all logical-session segments with no recovery record; verify ordinary quit still snapshots work.
- [ ] 1.6 Run expiry/activation/write-failure race checks; verify live sessions cannot expire mid-command and metadata/files agree after restart.
