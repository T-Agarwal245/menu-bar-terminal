## ADDED Requirements

### Requirement: Incremental durable session storage
Session output, commands, timestamps, last directory, and execution result SHALL be persisted incrementally with user-only access. Archival SHALL be reported complete only after required transcript data is durable.

#### Scenario: Restart after archive
- **WHEN** a session is archived and the app restarts
- **THEN** its complete saved output and metadata remain readable without a shell

### Requirement: Interrupted work and storage failures
Interrupted live work SHALL be recoverable as readable history without automatically restarting commands. A failed archive write SHALL retain the live session and expose an error. Metadata and file cleanup SHALL be recoverable after interruption.

#### Scenario: Archive cannot be written
- **WHEN** storage is full or a required transcript write fails
- **THEN** the session remains live and the user sees an archival error
