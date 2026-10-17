## 1. Implementation and verification

- [ ] 1.1 Add paginated full-text search over retained command/output text; verify a retained training metric is found without loading all snapshots and discarded/superseded text is not found.
- [ ] 1.2 Filter search/list/Reopen last consistently after expiry, deletion, restore, and activation; verify ineligible sessions never appear.
- [ ] 1.3 Add same-size archive details and Back navigation; verify countdown appears only in details, stars show indefinite retention, and no shell starts.
- [ ] 1.4 Add selected-output and retained-output copy plus text-file export for live and archived sessions; verify only the newest combined 2,000 rows are included and discarded/superseded output is absent.
- [ ] 1.5 Exercise large output search, bounded colored viewing, and export; verify retained output only, bounded memory, normal terminal screen behavior, no truncation notice, and no historical side effects.
