## ADDED Requirements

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
All normal quit entry points, including Cmd–Q, the application menu, and the popup Quit control, SHALL request confirmation before closing a session with active, starting, or uncertain work. Active work SHALL include processes waiting for input and attached background or suspended jobs. Confirmation SHALL be visible and unobscured above an open terminal popup, and cancellation SHALL restore terminal focus when the popup remains open. Reliably idle sessions SHALL quit without confirmation. Cancellation SHALL preserve the app, session, output, and work. The app SHALL NOT begin shutdown before required approval, and newly active or uncertain work SHALL NOT bypass confirmation through a stale idle classification. Force Quit and abrupt termination are outside this orderly shutdown guarantee; complete process cleanup SHALL NOT be promised for those paths.

#### Scenario: Quit shortcut with active work
- **WHEN** the user presses Cmd–Q while a command is running or waiting for input
- **THEN** the same confirmation used by the menu and popup Quit actions appears before any work is stopped
- **AND** confirmation proceeds with normal terminal shutdown

#### Scenario: Cancel quitting
- **WHEN** the user cancels a quit confirmation, including for a hidden session
- **THEN** the app and original session remain alive with their output and work intact

#### Scenario: Confirm quitting from an open popup
- **WHEN** the user requests normal quit while the terminal popup is open and work is active
- **THEN** the confirmation dialog appears in front of the terminal popup with usable controls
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
