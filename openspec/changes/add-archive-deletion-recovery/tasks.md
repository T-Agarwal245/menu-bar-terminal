## 1. Implementation and verification

- [ ] 1.1 Replace individual delete with atomic recoverable deletion and 30-minute deadline; verify starred exclusion and exact boundary handling.
- [ ] 1.2 Add restore using captured remaining ordinary retention; verify a near-expiry archive returns with the same remaining duration and elapsed recovery cannot restore.
- [ ] 1.3 Add immediate purge and extend the shared scheduler to recovery deadlines; verify sleep/launch cleanup and retryable file removal.
- [ ] 1.4 Build collapsed Recently deleted with count, restore/purge, and Delete all; verify hidden-at-zero behavior and section-specific purge.
- [ ] 1.5 Add Delete all archives with recovery default off each presentation; verify permanent and recoverable modes, common deadlines, clear outcome text, and transactional star protection.
