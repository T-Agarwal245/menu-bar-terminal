## ADDED Requirements

### Requirement: Bounded output handling
The app SHALL continuously drain active terminal output while hidden, save bounded snapshots on command completion and explicit lifecycle save events without periodic checkpoints or persistence polling, and keep display memory bounded rather than loading all saved sessions. Hiding running work SHALL NOT trigger saving or stop its shell; hidden completion SHALL save automatically while retaining the shell. Each saved session SHALL retain at most the newest 2,000 rendered rows with colors. Search and export SHALL access retained content only; discarded rows SHALL NOT require incremental loading or remain in indexes. Archival failure SHALL retain retryable output within this retention policy.

#### Scenario: Verbose hidden training job
- **WHEN** a hidden command writes a large log
- **THEN** it continues producing output and its newest 2,000 rendered rows are retained with colors without memory growing in proportion to the entire log
- **AND** search and export include only retained content
