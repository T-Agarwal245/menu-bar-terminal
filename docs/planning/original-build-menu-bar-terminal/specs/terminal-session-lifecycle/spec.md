## Purpose

Manage real shell sessions independently of popup visibility while preserving work and releasing disposable idle shells.

## ADDED Requirements

### Requirement: User zsh configuration
Each fresh terminal SHALL run interactive zsh with the user's normal startup configuration, including .zshrc. App-specific integration SHALL NOT require persistent changes to the user's zsh or kitty configuration.

#### Scenario: New terminal
- **WHEN** a new shell starts
- **THEN** the user's configured aliases and prompt are available

### Requirement: Idle dismissal
Dismissing an idle session without Keep idle or an unsubmitted draft SHALL archive its commands and output and terminate its shell. A subsequent normal terminal opening SHALL start a fresh session. An untouched empty shell SHALL be discarded without an empty archive.

#### Scenario: Finish ordinary work
- **WHEN** the user dismisses an idle session after running brew update
- **THEN** its transcript is archived and its shell ends
- **WHEN** the user opens the terminal normally
- **THEN** a fresh session opens

### Requirement: Hidden command lifetime
Dismissing a session with an active command SHALL preserve its shell and work. On hidden completion the shell SHALL remain alive until the user opens it and later dismisses it while idle, unless Keep idle or a draft changes dismissal handling. The app SHALL NOT infer completion merely from lack of output or kill background or suspended jobs merely because a prompt is visible.

#### Scenario: Continue after hidden completion
- **WHEN** a long command finishes while hidden and the user later opens the terminal
- **THEN** its output and original shell are available for another command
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

### Requirement: Draft grace period and restoration
A dismissed idle session with an unsubmitted command and Keep idle disabled SHALL remain live for five uninterrupted minutes hidden. Reopening SHALL cancel that timeout and preserve the same shell and draft. On timeout the app SHALL save output, directory, draft text and cursor position, and end the shell. Reopening the archive SHALL restore the draft into a fresh prompt without executing it. Active work SHALL take precedence over this timeout.

#### Scenario: Resume before timeout
- **WHEN** the user returns four minutes after dismissing a partially typed command
- **THEN** the original shell and unfinished command are present

#### Scenario: Resume after timeout
- **WHEN** the user returns after the hidden draft was archived at five minutes
- **THEN** the archive can reopen with a fresh shell and the unfinished command ready for editing, without execution

### Requirement: Archive switching safety
Opening an archive through History or Reopen last SHALL be disabled while the current session has active work or Keep idle enabled. Otherwise a current draft or session with executed commands SHALL be archived before switching, with a small warning explaining that transition. A fresh empty session SHALL be replaced directly. A starred current session SHALL retain its star when archived.

#### Scenario: Switching is blocked
- **WHEN** the current session is running a command or has Keep idle enabled
- **THEN** archive activation is unavailable with an explanation, while browsing history remains available

#### Scenario: Switching from an idle session
- **WHEN** the user activates an archive from an idle session containing commands or a draft
- **THEN** a small warning explains that the current session will be archived and it is saved before the selected archive opens

### Requirement: Close without saving
For an unstarred session, Close without saving SHALL terminate its owned work and discard the session transcript without creating an archive or Recently deleted entry. For starred active sessions this action SHALL be disabled and greyed out.

#### Scenario: Discard unstarred work
- **WHEN** the user invokes Close without saving on an unstarred session
- **THEN** its shell and owned programs end and no saved transcript remains for that session

### Requirement: Application quit
Explicitly quitting the app SHALL terminate all terminal processes it owns, including hidden running and Keep idle sessions. It SHALL NOT terminate unrelated kitty or other terminal processes.

#### Scenario: Quit with hidden work
- **WHEN** the user quits with a hidden running job
- **THEN** that job and its shell terminate and no helper continues them
