## 1. Implementation and verification

- [ ] 1.1 Install additive command-start and prompt hooks over a private channel; verify builtins, failures, silent commands, and preservation of existing hooks and exit status.
- [ ] 1.2 Capture directory and command metadata; verify nested shell and exec behavior and conservative handling when integration is absent.
- [ ] 1.3 Classify foreground, background, and suspended jobs from structured events and ownership; verify a prompt and silence never imply safe idleness.
- [ ] 1.4 Implement verified descendant ownership and bounded graceful/forced shutdown; verify pipelines, background jobs, suspended jobs, nested shells, exec, and detached descendants.
- [ ] 1.5 Add a transition-table harness and shutdown integration cases; verify unknown state retains work and quitting leaves unrelated kitty/terminal processes running.
