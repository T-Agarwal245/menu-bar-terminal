## 1. Implementation and verification

- [ ] 1.1 Add an accessible New session button; verify it remains inside the open popup and focuses the fresh terminal after replacement.
- [ ] 1.2 Serialize explicit replacement with shell-exit callbacks; verify idle replacement changes identity exactly once, repeated clicks do not create extra shells, and launch failures offer retry.
- [ ] 1.3 Confirm active, input-waiting, background, suspended, uncertain, and draft-containing sessions before destructive replacement; verify cancellation preserves work and identity/activity are rechecked before stopping.
- [ ] 1.4 Reuse attached-job shutdown semantics; verify confirmed replacement stops ordinary attached work while detached fixtures and unrelated terminals survive, and outside-click dismissal only hides the current session.
- [ ] 1.5 Record pre-storage behavior and acceptance evidence; verify no archival claim is made and the persistence plan explicitly owns save-before-replacement and storage-failure recovery.
