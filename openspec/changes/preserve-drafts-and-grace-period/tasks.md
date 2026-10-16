## 1. Implementation and verification

- [ ] 1.1 Capture ZLE buffer and cursor additively; verify multiline text, pasted input, representative widgets, and uncertain capture fallback.
- [ ] 1.2 Persist draft/cursor atomically with the transcript and restore through ZLE after a fresh prompt; verify no submission or execution occurs.
- [ ] 1.3 Add one reschedulable hidden-draft deadline; verify five-minute boundaries, cancellation on return, repeated hide/reopen, and wake reconciliation; verify explicit session exit cancels grace, archives immediately, and stale deadlines cannot affect the replacement.
- [ ] 1.4 Apply Keep idle and running/uncertain overrides; verify no active work or unreliable input is archived by timeout.
- [ ] 1.5 Allow safe draft archival during switching and remove temporary draft-only blocks; verify source preservation, target draft restoration, and failures retain current work.
