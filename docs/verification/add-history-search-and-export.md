# History search, Details, and output access

Verified on 2026-10-27 on the local Apple Silicon macOS graphical session, using a debug build. The change remains active until explicitly archived.

## Implementation and index evaluation

SQLite schema 6 adds a retained-word dictionary, an inverted character index, and word occurrences linked to logical sessions and command/output positions. Candidate retrieval intersects query characters for abbreviations and admits bounded character/length differences for typos, before Swift applies the same matcher used by snippet highlighting. Exact-only candidate retrieval and a plain trigram search would miss the required abbreviation example. No snapshot files are opened for search. Snapshot replacement and index replacement commit together; deletion removes postings and unreferenced dictionary entries transactionally. Version 5 migration builds the index without rewriting archives, their ordering, or retention deadlines.

The evaluation fixture contains 120 archives of 80 terminal-log rows each, including epoch/step numbers, `training loss`, paths, and flags. Five queries exercise exact, abbreviation, typo, flag, and path retrieval. They all return the requested bounded batch with continuation. A representative run completed all five searches, including snippet generation for 20 results each, in about 541 ms; SQLite occupied about 20 MB. Caching repeated-word snippet matches reduced the original five-query observation of about 1,207 ms. These observations selected the dictionary/character index over transcript scans. Index size is a material tradeoff: numeric vocabulary and repeated word occurrences consume space, and retained archive count still determines total disk use.

Ranking prioritizes exact matches, prefixes/substrings, ordered-letter abbreviations, and limited Damerau edit distance in that order. All query terms must match within one archive. Position/order and modest command boosts refine relevance; recency breaks ties. One- and two-character terms use exact/prefix matching only. Queries of at least seven characters allow two edits; other fuzzy-eligible terms allow one. Large abbreviation gaps are rejected. Text normalization ignores case and diacritics while snippets retain original text and UTF-16 highlight mappings.

## Automated coverage

The final full suite passed **83 tests with zero failures**. Both native search and recovery check suites passed. Run the full suite with:

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
```

Search tests cover fuzzy candidate recall, ranking, proximity, all-word matching, punctuation, short queries, original-text highlights, batched results, archive exclusion, active-session exclusion, delete/restore, transactional rollback and replacement, and schema migration. They also remove snapshot files before searching to prove search is independent of those files.

Inspection tests verify unchanged deadlines, deferred expiry while inspected, immediate expiry on release, activation handoff, and abandoned-inspection cleanup on restart. Native view tests verify snippets, read-only colored output, query preservation, and dismissal cleanup without launching a shell. Export tests verify plain-text file contents through the same asynchronous writer used by the save panel. Existing lifecycle, retention, recovery, PTY, and snapshot tests remain part of the full suite. A pre-existing shutdown fixture race was corrected to wait for a valid PID file value rather than force-unwrapping the contents immediately after file creation.

## Native checks

```sh
scripts/check-popup.sh --search-only
scripts/check-popup.sh --recovery-only
```

The search harness uses a private storage directory and isolated shell configuration. The recovery-control fixture temporarily suspends outside-click dismissal during scripted actions to avoid interference from real desktop clicks; dedicated popup/search checks exercise dismissal separately. It seeds 125 archives of 40 colored rows each, verifies initial and subsequent internal batches, debounced abbreviation/typo searches, rejection of superseded queries, highlighted snippets, same-size Details, selected copy and Copy all, and preservation of query, ordering, and scroll position on Back. It checks indefinite retention for stars. An injected storage clock verifies expiry across Back, Reopen, and popup dismissal, with failed expired Reopen leaving current work untouched. A second inspection while a command runs verifies that inspection does not interrupt it. Pending inspection cannot become active after the popup closes.

A live command emits 12,000 rows, then paced output and a completion marker. Capture/export retains at most 2,000 rows, includes already emitted partial output, excludes discarded rows and later output, and does not write over the durable completed-command recovery checkpoint. The immutable capture is exported to a text file and compared byte-for-byte with its readable text. Later command output leaves that capture unchanged. Rendering uses saved color data directly rather than replaying terminal controls; existing adversarial transcript tests continue to cover historical side effects and normal screen behavior.

The native harness saves `.build/search-results.png`, `.build/search-details.png`, and `.build/search-terminal.png` for visual review. These generated images are not tracked. Search logs are retained in `.build/search-checks.stdout` and `.build/search-checks.stderr`. The latest native run also writes `.build/popup-checks.stdout` and `.build/popup-checks.stderr`.

## Current-build measurements and limits

Representative native observations from the search harness:

| Observation | Result |
| --- | --- |
| Search UI response, including 150 ms debounce, query, snippets, and view updates | about 0.6 s for 125 archives |
| Capture of 2,000 rendered rows | about 117 ms |
| Hidden output sample | about 1.98% of one core, 153.1 MiB resident, over 2.13 s |
| Settled hidden idle sample | about 0.081% of one core, 150.6 MiB resident, over 3.18 s |
| Visible idle sample after reopening | about 4.43% of one core, 151.7 MiB resident, over 3.20 s |

CPU is measured with `getrusage(RUSAGE_SELF)` and resident memory with the current app's Mach task information. Shell commands and their child workloads run in other processes and are excluded from the reported CPU totals. App-side parsing, rendering, storage/index maintenance, and UI work are included. The hidden-output interval can overlap completion/index work; the idle interval follows persistence flush and settling. Visible idle includes the terminal's normal presentation activity after reopening. These short debug-build samples are observations, not production budgets or claims about larger archive collections. The fixture proves multiple batches and bounded transcript access, not constant disk use or constant latency at arbitrary collection sizes. Capture is a bounded synchronous read of terminal state; file writing runs off the main actor so disk I/O cannot block output draining.

## Code map maintenance

The required AST-only Graphify update completed without semantic API calls or separate backups. Its visual output uses an aggregated community view above 5,000 nodes. The updater reported partial extraction for two existing vendored SwiftTerm files (`MetalTerminalRenderer.swift` and `KittyGraphics.swift`) and no symbols for three JSON configuration files; these are code-map limitations, not compiler or test failures.
