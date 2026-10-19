## ADDED Requirements

### Requirement: Event-driven durable session storage
Session output, commands, timestamps, last directory, and execution result SHALL be saved automatically on each command completion, whether visible or hidden, with user-only access. Completion saves SHALL NOT require opening or acknowledging the terminal. Saving SHALL NOT itself end the live shell or mark it archived. The last completed-command snapshot SHALL remain durable while the next command runs; partial output and metadata from that running command SHALL NOT overwrite it. Saved output SHALL be capped at the newest 2,000 rendered rows with foreground/background colors. Searchable command/output content SHALL be limited to retained content, with discarded text removed from indexes. No truncation notice or disclaimer SHALL be shown. Archival SHALL be reported complete only after required transcript data is durable.

#### Scenario: Restart after archive
- **WHEN** a session is archived and the app restarts
- **THEN** its retained colored output (at most the newest 2,000 rendered rows) and metadata remain readable without a shell

### Requirement: Interrupted work and storage failures
After app crash, Force Quit, power loss, or confirmed normal quit during active work, recovery SHALL show the same last successfully saved completed-command state without automatically restarting commands or processes. The interrupted command and its partial output SHALL NOT be included. An idle session whose completion save succeeded SHALL recover its full retained output. Interrupted saves SHALL preserve the previous complete snapshot. Recovery guarantees SHALL depend on successful durable completion, not merely the arrival of a command-completion event. Metadata and file cleanup SHALL be recoverable after interruption.

A failed command-completion, idle-hide, or quit save SHALL show the same error-popup presentation, visible even when the terminal is hidden. The previous durable save SHALL remain intact and current bounded output SHALL remain available for retry. A failed archive write SHALL retain a still-live session. If explicit exit has already ended the shell, retain its transcript and recovery state for retry and delay replacement until saving succeeds.

#### Scenario: Interrupt the next command
- **WHEN** command A has been durably saved and command B is running when the app crashes, is Force Quit, loses power, or is normally quit after confirmation
- **THEN** recovery contains the retained session through A, excludes B and its partial output, and starts no historical work

#### Scenario: Force Quit while idle
- **WHEN** the latest command-completion save succeeded and the app is Force Quit while idle
- **THEN** the entire retained completed-command state remains recoverable

#### Scenario: Interrupted completion write
- **WHEN** abrupt termination interrupts a new completion save
- **THEN** recovery uses a complete committed snapshot rather than a partial or corrupted write

#### Scenario: Hidden completion save fails
- **WHEN** saving a command that completed while hidden fails
- **THEN** an error popup appears without requiring the user to open the terminal, the shell remains alive, and its bounded output is retained for retry

#### Scenario: Hide or quit save fails
- **WHEN** a required idle-hide or quit save fails
- **THEN** the same error-popup presentation appears, previous durable output remains intact, and a still-live session is not silently discarded

### Requirement: Immediate archival on explicit session exit
When exit ends the app-owned session shell, the app SHALL immediately archive the ended logical session, including final output and applicable metadata, before starting a fresh terminal session in the same popup. Popup visibility SHALL be preserved. Archival SHALL NOT wait for dismissal or a timeout and SHALL NOT be blocked by Keep idle, Star, draft grace, or any other retention flag. The replacement SHALL have a new session identity and default flags. Star SHALL retain its deletion protection on the ended archive when that feature is available.

#### Scenario: Exit and replace immediately
- **WHEN** exit ends the session shell
- **THEN** its final output is durably archived immediately and a fresh session starts without another popup activation

#### Scenario: Exit archival fails
- **WHEN** the shell has exited but its archive write fails
- **THEN** its transcript and recovery state remain available, an error is shown, and replacement waits for successful archival retry
