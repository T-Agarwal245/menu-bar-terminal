## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 12, extending the implemented native macOS app and its durable main specs. The app already stores retained snapshot text in SQLite and lists History metadata without loading transcript files. The deletion-recovery prerequisite is implemented and archived.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use indexed fuzzy search and internally batched metadata/results

Use a SQLite-backed search index over retained command/output text to narrow candidates, followed by fuzzy scoring supporting both abbreviations (for example, `trn los` matching `training loss`) and typos (`traning loss`). Ordinary full-text token matching alone is insufficient. Avoid comparing every query against every archived transcript. Debounce input, run searches off the UI thread, and cancel or ignore superseded requests so stale results cannot replace the current query. Load History metadata and search results in bounded internal batches, fetching further batches as the user scrolls. Present one continuous scrollable list without page controls, preserving the existing interface contract while avoiding loading every result at once. Replace index entries transactionally when snapshots change, removing discarded or superseded text. Filter deleted, expired, and live sessions consistently with Reopen last. Never load all transcripts to search.

Search uses two stages: indexed candidate retrieval in SQLite, then fuzzy ranking in Swift. Candidate retrieval itself must admit abbreviations and typos; exact-only retrieval followed by fuzzy ranking would lose valid matches. The representative-log evaluation selected a retained-word dictionary linked to archives, an indexed character lookup admitting abbreviations and bounded typo differences, and occurrence positions for ranking. Schema 6 builds and replaces this index transactionally. The shared Swift matcher limits short-query fuzziness and uses bounded edit distance and abbreviation gaps; repeated-word snippet scores are cached. See [the verification record](../../../docs/verification/add-history-search-and-export.md) for fixtures, recall checks, latency, and index-size observations.

Match case-insensitively while preserving original text for display. Support exact phrases, word prefixes, ordered-letter abbreviations within words, and limited typo tolerance. Every query word must match somewhere in the same archive; reward nearby matches in query order rather than treating scattered letters across the whole transcript as a match. Rank exact matches above prefixes, then abbreviations, then typo matches. Apply a modest command-match boost among otherwise comparable matches, never allowing a weak command match to outrank an exact output match. Use archive recency to break equally relevant results. Restrict one- and two-character query words to exact/prefix matching, limit typo tolerance on short words, and penalize large abbreviation gaps. Preserve useful matching for terminal punctuation, including `--dry-run`, `foo_bar`, and `src/main.swift`; normalization must not make these undiscoverable. An empty or cleared query shows ordinary eligible History in newest-first order.

Show a short matching snippet beneath each search result's command title and highlight the matched text, including noncontiguous abbreviation characters where applicable. Derive snippets and highlight ranges from the current retained text using the same normalization/match mapping as ranking, preserving original case and punctuation. A command-only match may use retained command text as its snippet. Fetch snippet text only for result batches rather than opening every snapshot.

### 2. Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars

Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars. Expose a separate Details action while preserving title-click reopening. Show the full last-command title, directory, archive time, retained colored output with selection/copy, and Copy all, Export text, Reopen, and Back actions without activating a shell. Preserve the History query, loaded results, and scroll position across Details; reconcile any archive changes on return without resetting navigation. Compute countdown text when visible through the shared scheduler/presentation updates rather than one timer per archive.

### 3. Temporarily protect inspected archives without renewing retention

Keep an inspected archive available while Details is open. This protection is distinct from fresh-shell activation: do not pause, reset, or extend its expiry deadline. Release protection on every route exit, including popup dismissal. If the deadline passed while inspecting an unstarred archive, apply the existing automatic-expiry deletion policy immediately on exit and remove it from ordinary History/search/Reopen last. Preserve Back navigation state for surviving results. Reconcile overdue expiry on restart after interruption; do not leave an abandoned inspection protection durable indefinitely.

### 4. Copy and export only the retained output

Copy-all and text-file export use the current retained snapshot, capped at the newest 2,000 rendered rows across old and new output. Export readable plain text without control sequences; colors remain in the saved viewing format. Preserve native selection/copy across saved and live output in the continuous terminal, with snapshot-only inspection/export remaining available without starting a shell. Live export takes one immutable snapshot of the currently retained old and new output, including the running command's partial output, at export invocation. Continue draining output and leave the command running; later output does not alter that snapshot. Do not wait for command completion or overwrite the last durable completed-command recovery state with this transient export capture. No shell is required to inspect or export archives, no discarded content is recovered, and no truncation notice is shown.

## Risks / Trade-offs

- [Search indexes expose ineligible records] -> Exercise expiry/delete/restore/star transitions against search.
- [Export loads huge logs into the renderer] -> Export the bounded retained text and verify discarded/superseded content is absent.
- [Fuzzy search or snapshot capture blocks interaction] -> Measure search latency, capture duration, CPU, and resident memory on representative large archive/output fixtures; distinguish command workload from app overhead. Record current-build idle and hidden-output observations rather than treating earlier proof measurements as current guarantees.
- [Inspection protection outlives the view] -> Cover Back, Reopen, dismissal, and restart, including deadlines passed during inspection.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
