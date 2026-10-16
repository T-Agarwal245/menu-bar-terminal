## ADDED Requirements

### Requirement: Bounded output handling
The app SHALL continuously drain active terminal output while hidden, persist large output incrementally, and keep terminal display memory bounded rather than loading all saved transcripts. Older output SHALL remain accessible through incremental loading and export. Archival failure SHALL NOT silently discard a live session's output.

#### Scenario: Verbose hidden training job
- **WHEN** a hidden command writes a large log
- **THEN** it can continue producing output, output is written to disk, and memory does not grow in proportion to the entire log
