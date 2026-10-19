## ADDED Requirements

### Requirement: Idle dismissal
Dismissing a safely idle session without Keep idle or an unsubmitted or uncertain draft SHALL durably archive its commands and output before terminating its shell. Running or uncertain work SHALL retain its shell. After successful retirement, no replacement shell SHALL start until the terminal is next opened. An untouched empty shell SHALL be discarded without an empty archive. Opening that terminal while its dismissal save is pending SHALL cancel retirement and retain the same shell, even when saving subsequently succeeds. Once shutdown has begun, an opening request SHALL wait for shutdown to finish and then open a fresh shell; the retired session SHALL remain available through History. History browsing alone SHALL NOT count as reopening the terminal. Retirement SHALL apply only to the dismissed session and SHALL NOT stop newly active or uncertain work.

#### Scenario: Finish ordinary work
- **WHEN** the user dismisses an idle session after running brew update
- **THEN** its transcript is archived and its shell ends
- **WHEN** the user opens the terminal normally
- **THEN** a fresh session opens

#### Scenario: Reopen during dismissal saving
- **WHEN** the user opens the terminal before its dismissal save finishes and before shutdown begins
- **THEN** the same shell becomes available and automatic retirement is canceled
- **AND** successful completion of the pending save does not stop that shell or commands subsequently entered into it

#### Scenario: Reopen during shutdown
- **WHEN** the user opens the terminal after dismissal shutdown has begun
- **THEN** the old shell finishes shutting down before a fresh shell opens
- **AND** its successfully archived transcript remains available through History

#### Scenario: Remain hidden after saving
- **WHEN** dismissal saving succeeds and the eligible terminal has not been reopened
- **THEN** its shell terminates and no replacement shell runs until the terminal is opened

### Requirement: Dismissal save failure choices
Failure to save or archive during dismissal SHALL preserve the live shell and unsaved content and show a session-specific error popup. Its default action SHALL be Cancel dismissal and enable Keep idle. This action SHALL retain the shell, leave the terminal hidden, and reflect Keep idle in the menu bar icon. Closing the error popup without selecting a destructive action SHALL have the same retention behavior. Use last stable save SHALL be offered only when the current session has a confirmed durable checkpoint; choosing it SHALL archive that checkpoint and retire the shell, discarding newer unsaved content. Discard SHALL remain available regardless of checkpoint availability: without a stable checkpoint it SHALL retire the current session without an archive; with one it SHALL abandon newer unsaved content and preserve the stable checkpoint for recovery. Other sessions' archives SHALL remain unchanged. If fallback archival fails, the same error choices SHALL be shown again without retiring the shell. Error actions SHALL NOT affect a replacement session or another session identity.

#### Scenario: Cancel failed dismissal
- **WHEN** saving on dismissal fails and the user accepts the default action or closes the error popup
- **THEN** dismissal retirement is canceled and Keep idle is enabled for that session
- **AND** its shell and output remain available without reopening the terminal
- **AND** the menu bar icon reflects Keep idle

#### Scenario: Fall back to the last stable save
- **WHEN** dismissal saving fails after an earlier checkpoint was durably saved and the user selects Use last stable save
- **THEN** only that confirmed checkpoint is archived before the shell retires
- **AND** newer unsaved content is discarded

#### Scenario: Fallback archival also fails
- **WHEN** archival of the selected stable checkpoint fails
- **THEN** the same error choices appear again and the shell remains live
- **AND** repeated failures do not bypass the user's choice to retain the shell or discard unsaved content

#### Scenario: Discard without a stable save
- **WHEN** dismissal saving fails without a confirmed checkpoint and the user selects Discard
- **THEN** the current shell retires without creating an archive
- **AND** older History entries remain unchanged

#### Scenario: Discard with a stable save
- **WHEN** a stable checkpoint exists and the user selects Discard after a dismissal save or fallback archival failure
- **THEN** the current shell retires and newer unsaved content is abandoned
- **AND** the existing stable checkpoint remains available for recovery without requiring the failed archival operation to succeed

#### Scenario: Stale error action
- **WHEN** an error action refers to a session that has since been replaced
- **THEN** it does not alter or terminate the replacement session

### Requirement: Hidden command lifetime
Dismissing a session with an active command SHALL preserve its shell and work and SHALL NOT trigger a save. The menu bar SHALL reflect running state. On command completion, output and metadata SHALL be automatically saved without opening or acknowledging the popup; save failure SHALL show the shared error popup and retain retryable output. Saving SHALL NOT itself archive or terminate the shell. On hidden completion the shell SHALL remain alive until the user opens it and later dismisses it while idle, unless Keep idle or a draft changes dismissal handling. The app SHALL NOT infer completion merely from lack of output or kill background or suspended jobs merely because a prompt is visible.

#### Scenario: Continue after hidden completion
- **WHEN** a long command finishes while hidden and the user later opens the terminal
- **THEN** its output has been automatically saved without user inspection and its original shell is available for another command
- **WHEN** the user dismisses it while safely idle
- **THEN** it is archived and the shell ends

#### Scenario: Command is waiting silently
- **WHEN** a command awaits input or produces no output while hidden
- **THEN** it remains active rather than being archived as idle

### Requirement: Keep idle
Keep idle SHALL be a per-session toggle. Enabled sessions SHALL retain their shell on dismissal even at an idle prompt. Disabling it SHALL restore normal dismissal rules. It SHALL NOT automatically carry over to a newly created session or be implied by Star.

#### Scenario: Retain an idle shell
- **WHEN** the user dismisses an idle session with Keep idle enabled
- **THEN** its original shell remains alive
- **AND** a newly created session defaults Keep idle to off

### Requirement: Conservative draft retention before capture
Until draft capture and restoration are available, an unsubmitted or uncertain draft SHALL retain its live shell on dismissal without an automatic timeout. History selection and Reopen last SHALL continue to permit switching after confirmation to discard the draft, under the existing target-loading, source-preservation, and active-work confirmation rules. Canceling confirmation SHALL preserve the original shell and draft. Draft text and cursor capture, restoration without execution, and the five-minute hidden-draft expiry SHALL remain deferred to preserve-drafts-and-grace-period.

#### Scenario: Dismiss unfinished input
- **WHEN** the user hides an idle shell containing an unfinished command
- **THEN** the shell and text remain live without an automatic timeout

#### Scenario: Confirm archive switching with a draft
- **WHEN** the user selects a loadable archive through History or Reopen last with unsubmitted or uncertain prompt input
- **THEN** the app requests confirmation to discard that input rather than blocking switching
- **WHEN** the user cancels
- **THEN** the original terminal returns with its shell and draft intact
- **WHEN** the user confirms
- **THEN** switching proceeds under the existing source-preservation rules

### Requirement: Explicit exit overrides retention
Explicit exit that terminates the session shell SHALL immediately follow the archive-before-replacement contract, regardless of Keep idle, visibility, or other retention flags. Dismissal retention and hidden completion acknowledgement SHALL NOT delay this transition. Keep idle SHALL default to off in the replacement.

#### Scenario: Exit with Keep idle enabled
- **WHEN** exit ends a session shell with Keep idle enabled
- **THEN** the ended session is immediately archived and replaced with a fresh session whose Keep idle is off
