## ADDED Requirements

### Requirement: Save before New session replacement
New session SHALL durably save the current session output before replacing it. Active or uncertain work SHALL retain its confirmation requirement. Cancellation SHALL leave work unchanged. A save failure before shutdown SHALL preserve the live session and expose a retryable error. After confirmed active shutdown, final output SHALL be drained and committed before a fresh shell starts; archival failure after exit SHALL preserve recovery data and delay replacement until saving succeeds.

#### Scenario: Save idle session
- **WHEN** the user selects New session while idle
- **THEN** the old output is durably saved before a fresh session starts

#### Scenario: Save confirmed active session
- **WHEN** the user confirms replacement of active work
- **THEN** output is saved before shutdown and final drained output is committed before starting fresh

#### Scenario: Storage failure
- **WHEN** saving fails before the current shell is stopped
- **THEN** the live session is retained with a retryable error

#### Scenario: Final archival failure
- **WHEN** final archival fails after confirmed shutdown
- **THEN** recovery data is retained and replacement waits for a successful retry

### Requirement: Quit preserves completed-command state
Normal quit during active work SHALL warn that the current command and attached work will be terminated and its unsaved output lost. Cancellation SHALL preserve the session and work unchanged. Confirmation SHALL preserve the last completed-command save and perform normal owned-session shutdown without saving the interrupted command, partial output, or output caused by shutdown. Pending saves of already completed commands SHALL be resolved before orderly quit; failures SHALL use the shared save-error popup. Normal quit while idle SHALL ensure completed output is saved before shutdown. App shutdown SHALL NOT invoke explicit-exit archival of interrupted work or start a replacement shell. Saved-content recovery SHALL match abrupt termination; orderly process cleanup is not guaranteed for Force Quit or crash.

#### Scenario: Cancel mid-command quit
- **WHEN** the user cancels the warning while a command runs
- **THEN** the same command and session continue without being stopped or discarded

#### Scenario: Confirm mid-command quit
- **WHEN** the user confirms quitting during a command after an earlier command was saved
- **THEN** attached work is stopped and only the last completed-command state remains saved, excluding shutdown output

#### Scenario: Quit idle
- **WHEN** normal quit occurs while reliably idle
- **THEN** completed output is durably saved before shutdown and save failures show the shared error popup
