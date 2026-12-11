## ADDED Requirements

### Requirement: Search and output access
History SHALL provide fuzzy search over only command text and output present in the retained content of eligible archives, supporting both abbreviated input and typographical errors. Discarded rows and superseded snapshot content SHALL NOT remain searchable. Users SHALL be able to copy selected output, copy all retained output (at most 2,000 rendered rows), and export it as a text file. Archived inspection, copy, and export SHALL NOT require starting a shell or executing old commands. Export SHALL produce readable plain text without terminal control sequences.

#### Scenario: Find a training result
- **WHEN** the user searches a metric printed by a prior training command
- **THEN** the matching saved session is discoverable and its output can be inspected and exported

#### Scenario: Discarded and replaced output
- **WHEN** old rows fall outside the retained 2,000-row tail or a continued session replaces its saved snapshot
- **THEN** search, copy-all, and export use only the current retained content
- **AND** no truncation notice or disclaimer is shown

#### Scenario: Abbreviated search
- **WHEN** eligible retained output contains `training loss` and the user searches `trn los`
- **THEN** the matching archive is discoverable

#### Scenario: Search with a typo
- **WHEN** eligible retained output contains `training loss` and the user searches `traning loss`
- **THEN** the matching archive is discoverable

### Requirement: Predictable fuzzy matching and ranking
Search SHALL match case-insensitively while preserving original text for display. It SHALL support exact phrases, word prefixes, ordered-letter abbreviations within words, and restrained typo tolerance. Every query word SHALL match within the same eligible archive. Ranking SHALL prefer exact matches over prefixes, prefixes over abbreviations, and abbreviations over typo matches, rewarding proximity and query order. Command matches SHALL receive a modest boost among otherwise comparable matches; weak command matches SHALL NOT outrank exact output matches. Recency SHALL break equivalent-relevance ties. One- and two-character query words SHALL use exact/prefix matching only; short-word typo tolerance SHALL be limited and large abbreviation gaps penalized. Paths, flags, and identifiers SHALL remain usefully searchable despite punctuation. An empty or cleared query SHALL show ordinary eligible History in newest-first order.

#### Scenario: Match quality outweighs command weighting
- **WHEN** one archive has an exact output match and another has only a weak fuzzy command match
- **THEN** the exact output match ranks higher
- **AND** otherwise comparable command matches receive a modest preference, with recency breaking equivalent-relevance ties

#### Scenario: All query words and proximity
- **WHEN** the user searches `training loss`
- **THEN** each result matches both query words within the same archive
- **AND** adjacent matches in query order rank above otherwise comparable widely separated matches

#### Scenario: Case, prefixes, and terminal punctuation
- **WHEN** retained content contains `Training Loss`, `--dry-run`, `foo_bar`, and `src/main.swift`
- **THEN** `train los` finds `Training Loss` regardless of case
- **AND** the flag, identifier, and path are discoverable using their displayed punctuation

#### Scenario: Short queries avoid excessive fuzziness
- **WHEN** a query word contains one or two characters
- **THEN** that word uses exact/prefix matching rather than typo or gapped abbreviation matching

#### Scenario: Clear the search
- **WHEN** the user clears the query
- **THEN** ordinary eligible History appears in newest-first order

### Requirement: Consistent noninterrupting live export
Live export SHALL capture all currently retained output at invocation, including previous retained output and the current command's partial output, capped at the newest 2,000 rendered rows. The command SHALL continue without interruption and export SHALL NOT wait for completion. Later output SHALL NOT alter the captured export. Export SHALL NOT replace the last durable completed-command recovery state with partial running-command output.

#### Scenario: Export during a running command
- **WHEN** a running command has emitted partial output and the user invokes Export
- **THEN** the file contains retained prior output and partial output captured at invocation
- **AND** the command continues, later output is excluded from that export, and completed-command recovery state is unchanged

### Requirement: Temporary archive inspection protection
Opening Details SHALL temporarily protect the inspected archive from expiry without extending, resetting, or pausing its deadline. Leaving Details, including popup dismissal, SHALL release inspection protection. If an unstarred archive's deadline passed while Details was open, leaving SHALL immediately apply the existing automatic-expiry deletion policy and exclude it from ordinary History, search, and Reopen last. Inspection protection SHALL NOT survive an interrupted inspection indefinitely.

#### Scenario: Expiry passes while inspecting
- **WHEN** an unstarred archive reaches its expiry deadline while Details is open
- **THEN** it remains inspectable and exportable until the user leaves Details
- **WHEN** the user leaves Details
- **THEN** automatic expiry is applied immediately and it disappears from ordinary History, search, and Reopen last

#### Scenario: Inspection ends before expiry
- **WHEN** the user leaves Details before the archive's deadline
- **THEN** protection ends and the original deadline remains unchanged

#### Scenario: Restart after interrupted inspection
- **WHEN** the app restarts after interruption during Details inspection
- **THEN** abandoned inspection protection does not prevent reconciliation of overdue expiry
