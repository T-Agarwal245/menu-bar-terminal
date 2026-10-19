## 1. Implementation and verification

- [ ] 1.1 Implement serialized lifecycle transitions from the activity events; verify a transition table for starting, running, idle, unknown, hidden, and closing states.
- [ ] 1.2 Archive safely idle used sessions and discard untouched blank sessions on dismissal; verify reopen starts fresh and archival failure preserves the shell.
- [ ] 1.3 Add per-session Keep idle control and working-directory label; verify new sessions default Keep idle off and retained sessions keep their toggle; explicit session exit must immediately archive and replace even with Keep idle enabled.
- [ ] 1.4 Add hidden completion/unread state with combined icons and text; verify no save on running hide, automatic completion save without opening, shared popup on save failure, retained shell after hidden completion, failure/success icons, Keep idle combinations, and acknowledgement only on opening the terminal.
- [ ] 1.5 Add an additive ZLE empty/nonempty-buffer indication, protect draft/uncertain input conservatively, and rerun activation guards; verify hidden input is retained, History navigation is harmless, and active work cannot be switched away.
