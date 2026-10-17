## 1. Implementation and verification

- [ ] 1.1 Add explicit safe-idle archive action and a paginated metadata list; verify persistence, empty history, and no archive shell processes.
- [ ] 1.2 Add equal-size terminal/history routes, Back, and Reopen last; verify ordering, disabled empty state, and browsing leaves the live session untouched.
- [ ] 1.3 Add transactional source-save and target-fetch activation; verify running/unknown/draft blocks, informational warning, blank replacement, and error recovery.
- [ ] 1.4 Show retained colored output directly above a fresh prompt in one continuous terminal in the saved directory using the same logical ID; verify repeated reopen/save replaces one entry with the newest combined 2,000 rows, updated title/time/applicable expiry, preserved stars, no old version, and failure-safe atomic replacement.
- [ ] 1.5 Add missing-directory fallback and command-based titles; verify home notice, Untitled session, truncation/hover, and that unsubmitted text never replaces the title.
