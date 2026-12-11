## 1. Search and History loading

- [x] 1.1 Evaluate indexed candidate retrieval on representative terminal logs before fixing index structures and scoring thresholds; add SQLite candidate retrieval that admits fuzzy matches and Swift ranking over retained command/output text; verify both `trn los` and `traning loss` find `training loss`, while discarded and superseded text cannot match, without loading all snapshots.
- [x] 1.2 Add internal batched metadata/result loading, debounced off-thread searches, and stale-request cancellation or rejection; verify continuous scrolling without page controls and that superseded results never replace the current query.
- [x] 1.3 Filter search/list/Reopen last consistently after expiry, deletion, restore, and activation; verify ineligible sessions never appear and replacement indexes remain consistent with committed snapshots.

- [x] 1.4 Verify exact/prefix/ordered-letter/typo ranking, all-query-word matching, proximity/order boosts, modest command weighting, recency tie-breaking, case-insensitive matching, short-query limits, abbreviation-gap penalties, terminal flags/paths/identifiers, and newest-first History on an empty or cleared query.
- [x] 1.5 Add short matching snippets beneath search-result titles with highlights mapped to original retained text; verify output-only, command-only, abbreviation, and punctuation matches, and load snippets only for result batches without shell activation.

## 2. Archive Details

- [x] 2.1 Add separate same-size Details with metadata, retained colored output, selection/copy, Copy all, Export text, Reopen, and Back; verify title-click reopening remains available, countdown appears only in Details, stars show indefinite retention, and inspection starts no shell or interrupts work.
- [x] 2.2 Preserve History query, results, and scroll position across Details; verify Back restores the prior state and reconciles changed or expired items without resetting surviving-result navigation.
- [x] 2.3 Add inspection-only expiry protection without changing deadlines; verify expiry during inspection is deferred until exit, then applied immediately, including Back, Reopen, popup dismissal, and restart after interruption.

## 3. Copy, export, and resource verification

- [x] 3.1 Add selected-output and retained-output copy plus plain-text export for archives and live sessions; verify the newest combined 2,000 rows only, readable hard line breaks, and absence of control sequences and discarded/superseded output.
- [x] 3.2 Capture an immutable live export at invocation including current partial output without interrupting the running command; verify later output is excluded, output continues draining, and the durable completed-command recovery state remains unchanged.
- [x] 3.3 Exercise large archive collections and verbose output across search, Details, and export; verify bounded retention, normal terminal screen behavior, no truncation notice, and no historical side effects. Record current-build idle/hidden CPU and resident memory, fuzzy-search latency, and capture duration, separating app overhead from command workload and documenting fixture sizes and measurement limits.
