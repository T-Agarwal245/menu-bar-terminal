# terminal-session-lifecycle Specification

## Purpose

Manage real shell sessions independently of popup visibility while preserving work and releasing disposable idle shells.

## Requirements

### Requirement: User zsh configuration
Each fresh terminal SHALL run interactive zsh with the user's normal startup configuration, including .zshrc. App-specific integration SHALL NOT require persistent changes to the user's zsh or kitty configuration.

#### Scenario: New terminal
- **WHEN** a new shell starts
- **THEN** the user's configured aliases and prompt are available

### Requirement: Interactive terminal input and resize
The popup SHALL host one interactive terminal with input, output, selection, copy, clipboard paste, and resize support. Command–V and Edit > Paste SHALL paste clipboard text into the focused terminal, including Unicode and multiline text, and SHALL respect the terminal program’s bracketed-paste mode. Hiding and reopening SHALL retain that same live shell until automatic archival is introduced.

#### Scenario: Interact across dismissal
- **WHEN** the user runs a command, hides the popup, and reopens it
- **THEN** the same shell and its output remain usable

#### Scenario: Paste clipboard text
- **WHEN** the terminal has focus and the user invokes Command–V or Edit > Paste with text on the clipboard
- **THEN** the foreground terminal program receives that text, including Unicode and line breaks, using bracketed-paste framing when enabled
- **AND** the popup stays open and retains terminal focus

#### Scenario: Paste after reopening or replacement
- **WHEN** the user reopens a hidden session or receives a fresh session after shell exit
- **THEN** clipboard paste remains available through the same keyboard shortcut and menu action

### Requirement: Replace an explicitly exited session
When exit ends the app-owned session shell, the app SHALL drain remaining output, reap that shell, and immediately start a fresh terminal session with a new identity in the same popup, preserving popup visibility. Before durable transcript storage exists, this transition SHALL NOT claim to archive the ended session. Exiting a nested shell or a rejected exit that leaves the session shell alive SHALL NOT replace the session. App shutdown SHALL NOT start a replacement shell.

#### Scenario: Exit the session shell
- **WHEN** exit terminates the app-owned session shell while the popup is open
- **THEN** a fresh terminal prompt appears in the same open popup without another activation

#### Scenario: Exit a nested shell
- **WHEN** exit returns from a nested shell to the still-running session shell
- **THEN** the same session remains active without replacement

### Requirement: Application quit
After any required quit confirmation, explicitly quitting the app SHALL close its terminal sessions and clean up attached shell jobs using normal terminal/shell hangup behavior, including hidden running and Keep idle sessions. It SHALL respect explicit detachment and hangup protection rather than forcibly terminating every process historically descended from its shells. It SHALL NOT terminate unrelated kitty or other terminal processes. Survival of detached work SHALL NOT require an app-managed persistent helper.

#### Scenario: Quit with hidden work
- **WHEN** the user confirms quitting with a hidden running job
- **THEN** the attached job that has not opted out of hangup termination and its shell terminate, and no helper continues them

#### Scenario: Quit with explicitly detached work
- **WHEN** a process has explicitly detached from shell job management, is protected from terminal hangup, and no longer depends on terminal input/output
- **AND** the user quits the app
- **THEN** the app does not deliberately terminate that process because it originated in the terminal
- **AND** the process can continue independently without an app-managed helper

#### Scenario: Backgrounding alone
- **WHEN** a job is started with `&` without explicit detachment or hangup protection
- **THEN** it remains subject to normal terminal/shell hangup behavior when the app quits

### Requirement: Normal quit confirmation
All normal quit entry points, including Cmd–Q, the application menu, and the popup Quit control, SHALL request confirmation before closing a session with active, starting, or uncertain work. Active work SHALL include processes waiting for input and attached background or suspended jobs. Confirmation from the popup Quit control SHALL be integrated into the popup UI; Command–Q and application-menu Quit SHALL use a native dialog visible and unobscured above an open terminal popup, and cancellation SHALL restore terminal focus when the popup remains open. Reliably idle sessions SHALL quit without confirmation. Cancellation SHALL preserve the app, session, output, and work. The app SHALL NOT begin shutdown before required approval, and newly active or uncertain work SHALL NOT bypass confirmation through a stale idle classification. Force Quit and abrupt termination are outside this orderly shutdown guarantee; complete process cleanup SHALL NOT be promised for those paths.

#### Scenario: Quit shortcut with active work
- **WHEN** the user presses Cmd–Q while a command is running or waiting for input
- **THEN** a native confirmation dialog appears before any work is stopped
- **AND** confirmation proceeds with normal terminal shutdown

#### Scenario: Cancel quitting
- **WHEN** the user cancels a quit confirmation, including for a hidden session
- **THEN** the app and original session remain alive with their output and work intact

#### Scenario: Confirm quitting from an open popup
- **WHEN** the user requests normal quit while the terminal popup is open and work is active
- **THEN** popup Quit shows confirmation inside the popup, while Command–Q and application-menu Quit show a native dialog in front of it with usable controls
- **WHEN** the user cancels
- **THEN** the popup, original session, and work remain intact, and terminal focus is restored

#### Scenario: Quit idle session
- **WHEN** a normal quit request finds a reliably idle session with no active or uncertain work
- **THEN** the app quits without confirmation

#### Scenario: Quit uncertain session
- **WHEN** a normal quit request finds starting or uncertain integration state
- **THEN** the app asks for confirmation rather than assuming it is safe to stop

#### Scenario: Activity changes before idle shutdown
- **WHEN** a session initially classified idle becomes active or uncertain before shutdown begins
- **THEN** the app requires confirmation before stopping it

### Requirement: Structured shell activity
The app SHALL distinguish starting, idle, running, and uncertain integration states using shell activity and job information. Silence or a visible prompt alone SHALL NOT prove idleness. Attached background and suspended work SHALL prevent disposable-idle classification. Verified independent work SHALL NOT by itself prevent disposable-idle classification; uncertain attachment SHALL remain non-disposable.

#### Scenario: Prompt with background job
- **WHEN** a command starts a background or suspended job and returns to a prompt
- **THEN** the session remains non-disposable

### Requirement: Command metadata and uncertain state
The app SHALL capture executed command text, exit status, and working directory without changing user hook behavior or command results. Missing integration SHALL retain work and expose an explanation.

#### Scenario: Unavailable integration
- **WHEN** shell activity cannot be classified reliably
- **THEN** the app retains the session and explains its uncertain state

### Requirement: Explicit new session replacement
New session SHALL replace a reliably idle session with a fresh shell and a new session identity. Active or uncertain sessions SHALL require confirmation before stopping attached work; waiting for input, background jobs, and suspended jobs SHALL count as active work. An unsubmitted command draft SHALL require confirmation before being discarded, even when no job is running; uncertain draft state SHALL also require confirmation. Cancellation SHALL preserve the current session, work, and unsubmitted draft. Replacement SHALL respect the Application quit requirement's detachment and hangup-protection semantics and SHALL NOT affect unrelated terminals. Before durable transcript storage is introduced, replacement SHALL NOT claim that old output was archived.

#### Scenario: Replace idle session
- **WHEN** the user selects New session at a reliably idle prompt with no unsubmitted draft
- **THEN** the old shell ends and a fresh shell with a new identity appears without restarting the app

#### Scenario: Confirm replacement of running work
- **WHEN** the user selects New session while attached work runs or waits for input
- **THEN** the app asks before stopping that work
- **AND** confirmation ends the current attached session using terminal shutdown semantics and starts a fresh one

#### Scenario: Cancel replacement
- **WHEN** the user cancels the replacement confirmation
- **THEN** the existing session identity, output, and work remain intact

#### Scenario: Confirm replacement with an unsubmitted draft
- **WHEN** the user selects New session with an unsubmitted command draft and no running job
- **THEN** the app asks before discarding the draft
- **AND** confirmation replaces the session with a fresh shell and a new identity

#### Scenario: Cancel replacement with an unsubmitted draft
- **WHEN** the user cancels New session confirmation while an unsubmitted command draft is present
- **THEN** the existing session identity, output, work, and draft remain intact

#### Scenario: Uncertain draft state
- **WHEN** the app cannot reliably determine whether an unsubmitted draft is present and the user selects New session
- **THEN** the app asks for confirmation rather than assuming the draft is empty

#### Scenario: Uncertain activity
- **WHEN** integration cannot reliably classify the session and the user selects New session
- **THEN** the app asks for confirmation rather than assuming it is idle

#### Scenario: Hide active work
- **WHEN** the user clicks outside while a command runs or waits for input
- **THEN** the popup hides and the same session remains alive without replacement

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
