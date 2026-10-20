## MODIFIED Requirements

### Requirement: Archive eligibility and exclusion of empty sessions
The app SHALL NOT create an empty archive through any path, including New session, History selection, Reopen last, shell exit, quit, or recovery. Eligibility SHALL require completed-command state, previously retained history from a reopened archive, or a reliably captured nonempty idle draft saved with its cursor under the draft grace or archive-switching contract. A draft-only session SHALL qualify without a completed command. Draft presence alone without reliable capture SHALL NOT authorize retirement. A completed command SHALL remain eligible even when it produced no output, since its command and execution result are retained. A fresh session with no completed command SHALL NOT become eligible because it has a prompt, startup output, metadata, or partial output from its first running command. Empty-title checks, screen-content checks, and archived/live flags alone SHALL NOT determine eligibility.

When an ineligible fresh session is retired after any required confirmation, it SHALL be discarded without an archive. Its unused checkpoint SHALL NOT survive as a history item or be recreated by pending writes or subsequent recovery, including when recovery has already changed that checkpoint's archival flag. Pending saves of already completed commands SHALL be resolved before deciding which completed state to preserve. These rules SHALL NOT erase previously retained history from a reopened archive.

#### Scenario: Replace an untouched session repeatedly
- **WHEN** the user presses New session on an untouched fresh session without completed commands or a draft, including repeatedly
- **THEN** a fresh shell replaces it without creating any archive entry or durable archive snapshot
- **AND** the complete History contents remain unchanged

#### Scenario: First running command has produced output
- **WHEN** the user confirms retiring a fresh session while its first command is still running, including through New session or opening an old archive
- **THEN** the session is discarded without an archive even if the command has produced visible partial output
- **AND** its command metadata, partial output, and shutdown output are not retained

#### Scenario: Empty checkpoint must not become recovered history
- **WHEN** an unused checkpoint exists after hiding, quitting, or an interrupted session and it contains no completed-command state, retained history, or durably captured eligible draft
- **THEN** recovery does not promote it into a history item
- **AND** disposing of its source removes the unused checkpoint even if its archival flag has already changed, without a pending write recreating it

#### Scenario: Completed command prints no output
- **WHEN** a command completes without printing output and its session is archived
- **THEN** its completed command and execution result make it eligible for archival

#### Scenario: Reopened history survives an interrupted first new command
- **WHEN** a session with retained historical content is reopened and its first new command is interrupted by a confirmed retirement
- **THEN** the previously retained history is preserved under the same logical identity
- **AND** the interrupted new command and its partial and shutdown output are excluded

#### Scenario: Draft-only timeout creates history
- **WHEN** a fresh safely idle session with no completed commands reaches its five-minute hidden-draft timeout with reliable nonempty text and cursor capture
- **THEN** one History item retains the draft, cursor, directory, and bounded output before the shell ends

#### Scenario: Switch from a draft-only source
- **WHEN** the user proceeds with switching from a safely idle fresh session containing a reliably captured nonempty draft
- **THEN** the draft and cursor make the source eligible and are durably saved before the selected archive opens

#### Scenario: Recover committed draft-only history
- **WHEN** the app restarts after a draft-only archive was durably committed
- **THEN** recovery retains that History item and its draft and cursor without starting a shell or executing input

## ADDED Requirements

### Requirement: Atomic archived draft and cursor preservation
When archiving a reliably captured idle draft through timeout or archive activation, the app SHALL save draft text, cursor position, directory, and bounded colored output as one committed logical state with user-only access. Multiline and pasted input SHALL retain its text and editable cursor position. Failed or interrupted writes SHALL preserve the previous complete durable state and retryable live work. Opening the archive SHALL restore its draft and cursor only after a fresh editable prompt is ready, without submitting input, executing it, or duplicating the draft in restored output. Existing archives without draft metadata SHALL continue to open normally. A draft SHALL NOT replace a previously executed command title or be recorded as an executed command.

#### Scenario: Restore a multiline draft
- **WHEN** an archive containing multiline or pasted draft text and a cursor in the middle is reopened
- **THEN** a fresh shell receives that text as editable input with the saved cursor, without executing any line

#### Scenario: Interrupted draft commit
- **WHEN** interruption occurs while saving output and draft metadata
- **THEN** recovery exposes a complete committed generation rather than output paired with partial or mismatched draft metadata

#### Scenario: Open an older archive
- **WHEN** a retained archive has no draft metadata
- **THEN** its output opens normally above a fresh prompt with no draft inserted

## REMOVED Requirements

### Requirement: Manual archive action
**Reason**: The explicit Archive session button has been removed. New session already saves eligible completed work before replacement, and automatic dismissal handles idle archival.
**Migration**: Use New session to save eligible completed work and start fresh. Its existing confirmation and draft-discard rules remain in force. Use History or Reopen last to switch while preserving a reliably captured idle draft, or let the five-minute hidden-draft grace expire.
