## 1. Implementation and verification

- [x] 1.1 Pin SwiftTerm behind a small adapter and embed its view in the popup; verify rendering, text selection, copy, resize, terminal focus, Escape forwarding/cancel recording without dismissal, removal of Close, and dismissal only by outside click or shortcut.
- [x] 1.2 Implement PTY startup, input forwarding, output draining, and child-exit notifications; verify interactive zsh, actual session-shell exit immediately creating a fresh session, nested/rejected exit preserving the session, and app quit not restarting it.
- [x] 1.3 Preserve user startup configuration, including ZDOTDIR and aliases; verify representative startup files and unchanged user/kitty configuration.
- [x] 1.4 Detach rendering while hidden and retain the session outside the view; verify a hidden verbose command completes and reopen returns to the same shell.
- [x] 1.5 Bound display scrollback and stop/reap the shell and known foreground group on quit; verify repeated sessions leave no directly owned shell behind.
- [x] 1.6 Wire Command–V and Edit > Paste through the native responder chain; verify Unicode/multiline clipboard text, bracketed-paste framing, empty/non-text clipboard handling, and paste after reopening and shell replacement using actual menu keyboard dispatch.
