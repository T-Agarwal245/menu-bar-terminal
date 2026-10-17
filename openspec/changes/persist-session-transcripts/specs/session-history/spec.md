## ADDED Requirements

### Requirement: Incremental durable session storage
Session output, commands, timestamps, last directory, and execution result SHALL be persisted incrementally with user-only access. Saved output SHALL be capped at the newest 2,000 rendered rows with foreground/background colors. Searchable command/output content SHALL be limited to retained content, with discarded text removed from indexes. No truncation notice or disclaimer SHALL be shown. Archival SHALL be reported complete only after required transcript data is durable.

#### Scenario: Restart after archive
- **WHEN** a session is archived and the app restarts
- **THEN** its retained colored output (at most the newest 2,000 rendered rows) and metadata remain readable without a shell

### Requirement: Interrupted work and storage failures
Interrupted live work SHALL be recoverable as readable history without automatically restarting commands. A failed archive write SHALL retain a still-live session and expose an error. If explicit exit has already ended the shell, the app SHALL instead retain its transcript and recovery state for retry, and SHALL NOT claim archival success or replace the session until saving succeeds. Metadata and file cleanup SHALL be recoverable after interruption.

#### Scenario: Archive cannot be written
- **WHEN** archival is attempted while the shell is still live and storage is full or a required transcript write fails
- **THEN** the session remains live and the user sees an archival error

### Requirement: Immediate archival on explicit session exit
When exit ends the app-owned session shell, the app SHALL immediately archive the ended logical session, including final output and applicable metadata, before starting a fresh terminal session in the same popup. Popup visibility SHALL be preserved. Archival SHALL NOT wait for dismissal or a timeout and SHALL NOT be blocked by Keep idle, Star, draft grace, or any other retention flag. The replacement SHALL have a new session identity and default flags. Star SHALL retain its deletion protection on the ended archive when that feature is available.

#### Scenario: Exit and replace immediately
- **WHEN** exit ends the session shell
- **THEN** its final output is durably archived immediately and a fresh session starts without another popup activation

#### Scenario: Exit archival fails
- **WHEN** the shell has exited but its archive write fails
- **THEN** its transcript and recovery state remain available, an error is shown, and replacement waits for successful archival retry
