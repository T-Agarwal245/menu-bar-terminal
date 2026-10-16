## Purpose

Preserve useful terminal output as searchable local history that can be extended using a fresh interactive shell.

## ADDED Requirements

### Requirement: Durable session transcripts
Archives SHALL persist commands, output, last working directory, star state, execution result, timestamps, and any saved draft across app restarts. Expired or Recently deleted sessions SHALL NOT appear in ordinary history or Reopen last.

#### Scenario: Inspect after restart
- **WHEN** the app restarts with an unexpired archive
- **THEN** its saved commands and output remain available without a resident shell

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

### Requirement: Search and output access
History SHALL search saved command text and output for eligible archives. Users SHALL be able to copy selected output, copy the complete transcript, and export it as a text file. These actions SHALL NOT require a shell to run or old commands to execute.

#### Scenario: Find a training result
- **WHEN** the user searches a metric printed by a prior training command
- **THEN** the matching saved session is discoverable and its output can be inspected and exported
