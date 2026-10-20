## ADDED Requirements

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

## MODIFIED Requirements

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
