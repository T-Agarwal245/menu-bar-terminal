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
New session SHALL apply the shared archive eligibility requirement before saving or archiving the source. A fresh session without a completed command or previously retained history SHALL be replaced without creating an archive. Active or uncertain work and unsubmitted drafts SHALL retain their existing confirmation requirements, and cancellation SHALL preserve the source unchanged. If the first command of a fresh session is still running, confirmation SHALL explain that the task will stop and nothing from that session will be archived. Confirmation SHALL discard its command, metadata, partial output, and shutdown output, even if visible output already exists.

For an eligible source with active or uncertain work, confirmed replacement SHALL preserve only the last successfully saved completed-command state or previously retained history, excluding the current task and shutdown output. Pending completed-command saves SHALL be resolved before replacement. An eligible safely idle source SHALL be durably saved before replacement. A required save or unused-checkpoint disposal failure before shutdown SHALL preserve the live source and expose a retryable error. Unused checkpoints SHALL NOT reappear as archives after replacement or recovery. The old shell SHALL finish shutting down before the fresh shell starts, respecting existing detachment rules.

#### Scenario: New session from an empty prompt
- **WHEN** the user selects New session before any command has completed and no retained history exists
- **THEN** the old session is discarded and a fresh shell starts without an archive

#### Scenario: New session during the first running command
- **WHEN** the user selects New session while a fresh session's first command is running
- **THEN** confirmation explains that the task will stop and nothing from the session will be archived
- **WHEN** the user confirms
- **THEN** the source is discarded without retaining its metadata, partial output, or shutdown output and a fresh shell starts
- **WHEN** the user cancels instead
- **THEN** the original session and running command remain unchanged

#### Scenario: New session during a later command
- **WHEN** the user confirms New session while work runs after an earlier command has been successfully saved
- **THEN** only that last completed-command state is archived before replacement
- **AND** the interrupted task and its partial and shutdown output are excluded

#### Scenario: New session from a reopened archive
- **WHEN** a reopened session is replaced without completing another command
- **THEN** its previously retained history remains preserved under the same logical identity

#### Scenario: Preservation or checkpoint disposal fails
- **WHEN** a required source save or unused-checkpoint disposal fails before shutdown
- **THEN** the source remains live and usable and the app reports a retryable error

#### Scenario: Save idle session
- **WHEN** the user selects New session while safely idle with completed work or retained history
- **THEN** the eligible source is durably archived before a fresh shell starts
- **AND** an untouched session without either kind of retained work is replaced without an archive

#### Scenario: Save confirmed active session
- **WHEN** the user confirms New session while attached work is active
- **THEN** only the last successfully saved completed-command state or previously retained history is preserved before replacement
- **AND** a fresh session whose first command is still running creates no archive, regardless of partial output

#### Scenario: Storage failure
- **WHEN** a required eligible-source save or unused-checkpoint disposal fails before shutdown
- **THEN** the live source is retained with a retryable error

#### Scenario: Final archival failure
- **WHEN** required archival of eligible completed work fails
- **THEN** replacement is delayed until saving succeeds, retaining a still-live source or eligible ended recovery state as applicable
- **AND** no empty placeholder archive is created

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

### Requirement: Conservative initial archive activation
Both History selection and Reopen last SHALL read, decode, and validate the target archive before saving, archiving, stopping, or removing the source session. If target loading fails, the app SHALL show an error and leave the original session, running work, output, and draft untouched. Active or uncertain work SHALL require confirmation explaining that attached work will stop and only the last successfully saved completed-command state will be archived. Confirmation SHALL discard the current running task and its command, metadata, partial output, and shutdown output, following the existing quit preservation and detachment rules. Pending completed-command saves SHALL be resolved before the switch. Cancellation SHALL leave work unchanged. When a safely idle session contains reliably captured nonempty prompt input, archive activation SHALL save its draft text and cursor atomically with output and directory before replacement, including when no command has completed. A small warning SHALL explain that the current session and draft will be archived. Unknown or failed draft capture SHALL retain the live source and block activation rather than risk losing input. Canceling SHALL preserve the source session, output, and draft. Keep idle SHALL NOT block an explicit archive switch or bypass active-work confirmation. If a fresh source session has no completed command, previously retained history, or reliably captured idle draft, confirmed activation SHALL stop it without creating a source archive, even if its first running command has produced partial output. The confirmation SHALL explain that nothing from the current session will be archived. Otherwise a used source session SHALL be durably archived before replacement, with an informational warning; an untouched blank session SHALL be replaced directly without an archive or a recoverable empty history item. All source preservation SHALL obey the shared archive eligibility requirement. Fetching or saving failures SHALL leave the source usable.

#### Scenario: Switch safely
- **WHEN** an archive is selected from a used, safely idle session
- **THEN** the source is saved before the target opens and the transition is explained

#### Scenario: Confirm discarding an unfinished command
- **WHEN** an archive is selected while the current prompt contains an unsubmitted command, such as `python main.py --`
- **THEN** the app explains that the current session and reliably captured draft will be archived before switching
- **WHEN** the user cancels
- **THEN** the live session and its typed command remain intact
- **WHEN** the user confirms
- **THEN** the draft text and cursor are durably saved with the source before the target opens, even if no command has completed

#### Scenario: Uncertain draft state
- **WHEN** the app cannot reliably determine whether unsubmitted prompt input is present and the user selects an archive
- **THEN** activation is blocked and the live shell and its input remain available until capture is reliable

#### Scenario: Selected archive cannot load
- **WHEN** the selected archive is missing, unreadable, corrupt, or unsupported
- **THEN** the app shows an error without archiving, stopping, or removing the source session
- **AND** the original session remains usable with its work, output, and draft intact

#### Scenario: Confirm switching during active work
- **WHEN** an archive has loaded successfully and the current session has active work after an earlier command completed
- **THEN** the app warns that the task will stop and only the last successfully saved completed-command state will be retained
- **WHEN** the user cancels
- **THEN** the current task and session continue unchanged
- **WHEN** the user confirms
- **THEN** the source archive retains only the last successfully saved completed-command state, excluding the current task and shutdown output
- **AND** the source shell is retired before the selected archive opens in a fresh shell

#### Scenario: Source save fails
- **WHEN** the target is loadable but the required source save fails before shutdown
- **THEN** the original live session remains usable and the app reports a retryable error

#### Scenario: Switch while the first command is running
- **WHEN** the selected archive loads successfully while the first command of the current session is still running and no command has completed
- **THEN** the app asks for confirmation and explains that the task will stop and nothing from the current session will be archived
- **WHEN** the user confirms
- **THEN** the current session stops and the selected history item opens without creating a source archive
- **AND** the interrupted command, its metadata, partial output, and shutdown output are discarded
- **WHEN** the user cancels instead
- **THEN** the current session and running command remain unchanged

#### Scenario: Keep idle does not block explicit switching
- **WHEN** the user selects an archive with Keep idle enabled
- **THEN** switching follows the same source-save and confirmation rules, including confirmation before stopping active work
- **AND** Keep idle does not carry over to the replacement session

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
An unsubmitted draft SHALL follow the five-minute grace rule when capture is reliable. Unknown or failed draft integration SHALL retain the shell without automatic retirement and block archive activation rather than risk losing input. Reliable idle drafts SHALL be saved with their cursor before archive activation, even with no completed commands. Active or uncertain work SHALL retain the existing confirmed-switch behavior and preserve only the last successfully saved completed-command state or previously retained history; in-flight input and partial output SHALL NOT be treated as an idle draft.

#### Scenario: Dismiss unfinished input
- **WHEN** the user hides a safely idle shell containing reliably captured unfinished input with Keep idle off
- **THEN** its shell, draft, and cursor remain live for five uninterrupted minutes hidden
- **AND** it is then durably archived under the draft grace rule before its shell ends

#### Scenario: Draft capture becomes uncertain
- **WHEN** the app cannot reliably capture the current idle editable buffer
- **THEN** the session remains live without destructive timeout or archive switching

#### Scenario: Confirm archive switching with a draft
- **WHEN** the user proceeds with archive activation from a safely idle session containing a reliable draft
- **THEN** its draft and cursor are saved with the source before the target opens

### Requirement: Explicit exit overrides retention
Explicit exit that terminates the session shell SHALL immediately follow the archive-before-replacement contract, regardless of Keep idle, visibility, or other retention flags. Dismissal retention and hidden completion acknowledgement SHALL NOT delay this transition. Keep idle SHALL default to off in the replacement. Any pending draft deadline SHALL be cancelled. Reliably captured applicable draft metadata SHALL be saved with an eligible ended session without waiting for grace. A cancelled or stale deadline SHALL NOT affect a replacement session. Archival failures SHALL retain the ended transcript for retry and delay replacement.

#### Scenario: Exit with Keep idle enabled
- **WHEN** exit ends a session shell with Keep idle enabled
- **THEN** the ended session is immediately archived and replaced with a fresh session whose Keep idle is off

#### Scenario: Exit before grace expires
- **WHEN** the session shell exits while its hidden-draft deadline is pending
- **THEN** its deadline is cancelled and eligible ended state is durably archived before replacement without waiting for timeout
- **AND** the old deadline cannot archive or terminate the replacement

### Requirement: Draft grace period and restoration
A dismissed safely idle session with reliably captured nonempty unsubmitted input and Keep idle disabled SHALL remain live for five uninterrupted minutes hidden, even when no command has completed. Opening the terminal SHALL cancel the deadline and preserve the same shell, draft, and cursor. Browsing History alone SHALL NOT count as opening the terminal. At expiry the app SHALL durably archive retained output, directory, draft text, and cursor position before ending the shell. The archive SHALL be a History item even for a draft-only session. No replacement shell SHALL start until the terminal is opened. Opening the archive SHALL restore the draft into a fresh prompt for editing without executing it.

Keep idle, active work, and uncertain activity or input capture SHALL prevent timeout retirement. A deadline SHALL apply only to its originating session and SHALL be revalidated before saving and shutdown, including after wake. Save failures SHALL retain the live shell and draft and use the existing dismissal-save failure choices. Returning before shutdown begins SHALL cancel retirement; once shutdown begins, returning SHALL wait for completion and open a fresh shell.

#### Scenario: Resume before timeout
- **WHEN** the user opens the terminal four minutes after hiding an idle draft
- **THEN** the original shell, draft, and cursor remain and its pending deadline is cancelled
- **AND** a later dismissal starts a new five-minute interval

#### Scenario: Archive a fresh draft-only session
- **WHEN** a fresh session with no completed commands and a reliably captured nonempty draft remains safely idle and hidden for five minutes with Keep idle off
- **THEN** output, directory, draft text, and cursor are durably saved as one History item before its shell ends
- **AND** reopening that archive restores editable text and cursor in a fresh shell without execution

#### Scenario: Resume after timeout
- **WHEN** the user opens an archive created by draft timeout
- **THEN** the saved input and cursor are restored at a fresh prompt without submission or replay of old commands

#### Scenario: Timeout is no longer safe
- **WHEN** a draft deadline fires after the terminal has reopened, the session has been replaced, Keep idle has been enabled, or work or capture has become active or uncertain
- **THEN** that deadline does not retire the session or any replacement

#### Scenario: Wake after grace expires
- **WHEN** the app wakes after the hidden draft's five-minute interval has elapsed
- **THEN** it reconciles the deadline and archives only if the same session is still hidden, safely idle, reliably captured, and not protected by Keep idle

#### Scenario: Draft archival fails
- **WHEN** saving a draft at timeout fails
- **THEN** the shell and draft remain available and the existing dismissal-save failure choices are shown

### Requirement: Close without saving
For an unstarred session, Close without saving SHALL terminate its owned work and discard the session transcript without creating an archive or Recently deleted entry. For starred active sessions this action SHALL be disabled and greyed out. Protection SHALL be rechecked transactionally at action time; stale actions SHALL NOT discard starred content. For a resumed unstarred session, discard SHALL remove the entire logical transcript, including prior saved segments.

#### Scenario: Discard unstarred work
- **WHEN** the user invokes Close without saving on an unstarred session
- **THEN** its shell and owned programs end and no saved transcript remains for that session

### Requirement: Explicit exit preserves archive protection
Explicit session-shell exit SHALL immediately archive the ended logical session regardless of Star, Keep idle, grace, or any other retention flag, then start a fresh session with default flags. The ended archive SHALL preserve its Star state and follow the normal archive expiry policy. This transition SHALL NOT be treated as Close without saving or dismiss the popup.

#### Scenario: Exit a starred retained session
- **WHEN** exit ends a session shell with Star and Keep idle enabled
- **THEN** the session is immediately archived with Star preserved and no expiry, and the replacement starts with Star and Keep idle off
