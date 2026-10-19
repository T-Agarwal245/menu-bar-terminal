## ADDED Requirements

### Requirement: Conservative initial archive activation
Both History selection and Reopen last SHALL read, decode, and validate the target archive before saving, archiving, stopping, or removing the source session. If target loading fails, the app SHALL show an error and leave the original session, running work, output, and draft untouched. Active or uncertain work SHALL require confirmation explaining that attached work will stop and only the last successfully saved completed-command state will be archived. Confirmation SHALL discard the current running task and its command, metadata, partial output, and shutdown output, following the existing quit preservation and detachment rules. Pending completed-command saves SHALL be resolved before the switch. Cancellation SHALL leave work unchanged. When the current session contains unsubmitted prompt input, or draft state is uncertain, the app SHALL ask for confirmation before discarding it. Canceling SHALL preserve the source session, output, and draft; confirming SHALL continue activation. If a fresh source session has no completed command or previously retained history, confirmed activation SHALL stop it without creating a source archive, even if its first running command has produced partial output. The confirmation SHALL explain that nothing from the current session will be archived. Otherwise a used source session SHALL be durably archived before replacement, with an informational warning; an untouched blank session SHALL be replaced directly without an archive or a recoverable empty history item. All source preservation SHALL obey the shared archive eligibility requirement. Fetching or saving failures SHALL leave the source usable.

#### Scenario: Switch safely
- **WHEN** an archive is selected from a used, safely idle session
- **THEN** the source is saved before the target opens and the transition is explained

#### Scenario: Confirm discarding an unfinished command
- **WHEN** an archive is selected while the current prompt contains an unsubmitted command, such as `python main.py --`
- **THEN** the app asks for confirmation before switching
- **WHEN** the user cancels
- **THEN** the live session and its typed command remain intact
- **WHEN** the user confirms
- **THEN** archive activation continues under the normal save and switch rules

#### Scenario: Uncertain draft state
- **WHEN** the app cannot reliably determine whether unsubmitted prompt input is present and the user selects an archive
- **THEN** the app asks for confirmation rather than assuming the prompt is empty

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

## MODIFIED Requirements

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
