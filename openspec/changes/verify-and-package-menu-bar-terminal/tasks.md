## 1. Implementation and verification

- [ ] 1.1 Run combined idle archival, hidden command, unread completion, Keep idle, draft timeout, archive switching, continuation, and explicit-quit workflows; record results against all five capability specs.
- [ ] 1.2 Run seven-day expiry, repeated unstar, 30-minute recovery, stars, and both bulk modes with controlled time; verify records/files agree after restart.
- [ ] 1.3 Profile empty idle, hundreds of archives, retained shells, hidden noisy output, and repeated archive/reopen cycles; record CPU, wakeups, memory, processes, and resource recovery.
- [ ] 1.4 Investigate continuous redraw/polling, orphan processes, or memory growth proportional to stored output; verify fixes with the failing scenario and record any remaining limitations.
- [ ] 1.5 Deliver clean-build/run documentation, exact compatibility versions, measurements, and a local packaged app; repeat the primary workflow on the target Mac.
