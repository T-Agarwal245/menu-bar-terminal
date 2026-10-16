## 1. Implementation and verification

- [ ] 1.1 Add explicit safe-idle archive action and a paginated metadata list; verify persistence, empty history, and no archive shell processes.
- [ ] 1.2 Add equal-size terminal/history routes, Back, and Reopen last; verify ordering, disabled empty state, and browsing leaves the live session untouched.
- [ ] 1.3 Add transactional source-save and target-fetch activation; verify running/unknown/draft blocks, informational warning, blank replacement, and error recovery.
- [ ] 1.4 Open old output followed by a fresh shell in the saved directory using the same logical ID; verify brew update -> archive -> reopen -> brew upgrade and repeated extension.
- [ ] 1.5 Add missing-directory fallback and command-based titles; verify home notice, Untitled session, truncation/hover, and that unsubmitted text never replaces the title.
