## ADDED Requirements

### Requirement: Idle dismissal
Dismissing an idle session without Keep idle or an unsubmitted draft SHALL archive its commands and output and terminate its shell. A subsequent normal terminal opening SHALL start a fresh session. An untouched empty shell SHALL be discarded without an empty archive.

#### Scenario: Finish ordinary work
- **WHEN** the user dismisses an idle session after running brew update
- **THEN** its transcript is archived and its shell ends
- **WHEN** the user opens the terminal normally
- **THEN** a fresh session opens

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

#### Scenario: Override draft timeout
- **WHEN** a hidden draft session has Keep idle enabled
- **THEN** it remains live beyond five minutes

### Requirement: Conservative draft retention before capture
Until draft capture and restoration are available, an unsubmitted or uncertain draft SHALL retain its live shell on dismissal and block archive switching. No draft timeout SHALL destroy unrecorded text.

#### Scenario: Dismiss unfinished input
- **WHEN** the user hides an idle shell containing an unfinished command
- **THEN** the shell and text remain live without an automatic timeout

### Requirement: Explicit exit overrides retention
Explicit exit that terminates the session shell SHALL immediately follow the archive-before-replacement contract, regardless of Keep idle, visibility, or other retention flags. Dismissal retention and hidden completion acknowledgement SHALL NOT delay this transition. Keep idle SHALL default to off in the replacement.

#### Scenario: Exit with Keep idle enabled
- **WHEN** exit ends a session shell with Keep idle enabled
- **THEN** the ended session is immediately archived and replaced with a fresh session whose Keep idle is off
