## ADDED Requirements

### Requirement: Fresh-shell continuation
Activating an archive SHALL display its retained colored output directly above a usable fresh zsh prompt in the saved working directory within one continuous terminal surface. Saved and new output SHALL share scrolling and selection without separate panes or pane labels, duplicated idle prompts, or unused-screen gaps. The app SHALL NOT rerun old commands or require restoration of old variables or processes. Further commands SHALL extend the same logical session. Subsequent archiving SHALL atomically replace that same history entry with the newest 2,000 rendered rows across retained old and new output, preserving colors. It SHALL update the last-executed-command title, archival timestamp, and applicable expiry deadline without creating a duplicate item or retaining a separately accessible old version. Existing star protection SHALL be preserved; when expiry is introduced, rearchiving an unstarred session SHALL start a new seven-day period. A failed save SHALL retain the previous durable entry and retryable current work until replacement succeeds.

#### Scenario: Continue package maintenance
- **WHEN** a user reopens archived brew update output and runs brew upgrade
- **THEN** the saved update output and fresh upgrade output are viewable in the same continuous terminal and their newest combined 2,000 rows replace the same history entry on archival

#### Scenario: Saved directory no longer exists
- **WHEN** an archive's saved directory is unavailable
- **THEN** the shell starts in the user's home directory and the popup explains the fallback while retaining the old output

#### Scenario: Repeated reopening replaces the same entry
- **WHEN** a session is reopened, used, and archived repeatedly
- **THEN** exactly one history entry exists for its logical identity with its latest retained output, title, archival time, and applicable expiry
- **AND** no separately accessible previous version remains after a successful save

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
