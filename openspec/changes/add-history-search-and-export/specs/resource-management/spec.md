## ADDED Requirements

### Requirement: Bounded output handling
The app SHALL continuously drain active terminal output while hidden, save bounded snapshots on command completion and explicit lifecycle save events without periodic checkpoints or persistence polling, and keep display memory bounded rather than loading all saved sessions. Hiding running work SHALL NOT trigger saving or stop its shell; hidden completion SHALL save automatically while retaining the shell. Each saved session SHALL retain at most the newest 2,000 rendered rows with colors. Search and export SHALL access retained content only; discarded rows SHALL NOT require incremental loading or remain in indexes. Archival failure SHALL retain retryable output within this retention policy.

#### Scenario: Verbose hidden training job
- **WHEN** a hidden command writes a large log
- **THEN** it continues producing output and its newest 2,000 rendered rows are retained with colors without memory growing in proportion to the entire log
- **AND** search and export include only retained content

### Requirement: Responsive bounded search and inspection
History and search SHALL load results incrementally without loading every transcript or rendering every archive row up front. Search SHALL retrieve candidates through an index that admits abbreviation and typo matches before fuzzy ranking, without comparing each query against every archived transcript. Snippet loading SHALL be bounded to result batches. Search SHALL keep the interface responsive and prevent superseded queries from replacing current results. Search SHALL NOT introduce periodic background searching while idle. Details SHALL load only the selected retained transcript; live export SHALL use a bounded capture while terminal output continues draining.

#### Scenario: Search a large archive collection
- **WHEN** the user searches and scrolls a large archive collection
- **THEN** results are fetched incrementally in a continuous list without loading all transcript files
- **AND** interaction remains responsive

#### Scenario: Replace a pending query
- **WHEN** the user changes the query before an earlier search completes
- **THEN** the earlier result cannot replace results for the current query
