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
