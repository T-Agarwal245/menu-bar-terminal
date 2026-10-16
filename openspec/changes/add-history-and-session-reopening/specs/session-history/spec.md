## ADDED Requirements

### Requirement: Fresh-shell continuation
Activating an archive SHALL display its old commands and output followed by a usable fresh zsh prompt in the same terminal view and saved working directory. The app SHALL NOT rerun old commands or require restoration of old variables or processes. Further commands SHALL extend the same logical session, and subsequent archiving SHALL save the extended transcript.

#### Scenario: Continue package maintenance
- **WHEN** a user reopens archived brew update output and runs brew upgrade
- **THEN** the new prompt and upgrade output appear beneath the saved update output and both remain in the next archive

#### Scenario: Saved directory no longer exists
- **WHEN** an archive's saved directory is unavailable
- **THEN** the shell starts in the user's home directory and the popup explains the fallback while retaining the old output

### Requirement: Last-command titles
Each session SHALL use its most recently executed command as its title, updating on each execution. The interface SHALL truncate long titles with an ellipsis and provide the full saved command on hover. An unsubmitted draft SHALL NOT replace a previously executed command title.

#### Scenario: Long command
- **WHEN** the last executed command exceeds row width
- **THEN** the row shows a truncated title and hover reveals its complete command

### Requirement: Manual archive action
Before automatic idle archival is introduced, the user SHALL be able to archive a safely idle session explicitly. The action SHALL retain running, uncertain, or unsubmitted-draft sessions, and SHALL report write failures without losing current work.

#### Scenario: Save current idle work
- **WHEN** the user archives an idle session after executing a command
- **THEN** its output is saved, its shell ends, and a fresh session can be opened
