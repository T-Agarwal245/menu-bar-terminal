# session-history Specification

## Purpose

Preserve a bounded view of previous terminal output with its colors so users can revisit results while working in a fresh shell.

## Requirements

### Requirement: Safe historical rendering
Saved output SHALL be displayed as read-only content without executing saved commands, writing historical data or protocol replies to the new PTY, changing or reading the clipboard through historical controls, answering old terminal queries, or making external requests. Explicit user copy actions SHALL remain available.

#### Scenario: Historical control sequence
- **WHEN** a saved-output fixture includes clipboard controls, terminal queries, or external-request controls
- **THEN** readable output remains viewable without performing those historical effects or sending historical bytes to the fresh shell

### Requirement: Bounded colored saved output
The saved-output view SHALL retain at most the newest 2,000 rendered rows, including any captured screen rows, and SHALL preserve their text, hard row boundaries, and foreground/background colors; wide rows SHALL follow normal terminal soft wrapping and resize reflow. Older rows MAY be discarded. The UI SHALL NOT show a truncation notice or disclaimer for this limit. Capture and restoration SHALL NOT require retaining all earlier output in memory or loading historical pages.

#### Scenario: Colored output is restored
- **WHEN** saved rows contain colored errors, passing results, and multiline text
- **THEN** their text and colors are visible when the fixture is restored

#### Scenario: Output exceeds the retained limit
- **WHEN** a fixture produces more than 2,000 rendered rows
- **THEN** the saved view contains only the newest 2,000 rows
- **AND** retained snapshot and display memory depend on the retained rows and their content rather than the full historical row count

### Requirement: Continuous saved-output terminal
The proof SHALL show saved command/output text directly above a fresh interactive zsh prompt in one continuous terminal surface, with one scroll and selection model. There SHALL be no separate saved/live panes or pane labels. Reopening after a command such as ls SHALL look like continuing the terminal, without replaying that command, duplicating its idle prompt, or inserting unused screen-padding rows before the fresh prompt. Selection and copy SHALL work within saved output and across the saved/live boundary. Resizing SHALL use normal terminal wrapping and reflow while updating the live PTY. Production persistence and archive navigation are introduced separately.

#### Scenario: Reopen after ls
- **WHEN** a saved-output fixture containing ls and its listing is reopened
- **THEN** the command and listing appear immediately above the fresh usable prompt in the same terminal surface
- **AND** ls is not executed again and no split-pane labels or unused-screen gap appear

#### Scenario: View old results and run a new command
- **WHEN** a saved-output fixture is opened and the user enters a new command
- **THEN** saved output and new command/output share the same terminal scrollback
- **AND** the fresh shell receives only new input

#### Scenario: Resize and copy saved output
- **WHEN** the user resizes the popup and copies selected saved and newly generated text
- **THEN** selection spans the continuous terminal, preserves text and hard row breaks, and wide output remains accessible through normal wrapping
- **AND** the fresh terminal remains interactive at its updated dimensions

### Requirement: Normal terminal screen behavior
Saved output SHALL reflect normal terminal buffer behavior. Temporary alternate-screen applications such as vim and top SHALL contribute only content available at capture time; discarded screens SHALL NOT be reconstructed.

#### Scenario: Full-screen application exits normally
- **WHEN** vim or top exits and the terminal returns to the normal shell buffer before saving
- **THEN** restoration shows the available normal-buffer output without reconstructing discarded application screens

### Requirement: Output restoration does not restore runtime state
Opening saved output SHALL start fresh shell runtime state using normal user startup configuration. It SHALL NOT restore the old shell's variables, restart or resume its processes, or rerun saved commands. Hiding and reopening an existing live session SHALL retain its existing behavior and SHALL NOT be treated as saved-output restoration.

#### Scenario: Session ended during a running command
- **WHEN** output saved from a session running ping or a training job is opened after that session ended
- **THEN** its saved output is visible with a fresh shell prompt
- **AND** the previous command or process is not restarted or resumed

#### Scenario: Previous variables are not restored
- **WHEN** saved output from a shell with session-specific variables is opened
- **THEN** those variables are not restored from the saved session
- **AND** the new shell uses its normal startup configuration

### Requirement: Event-driven durable session storage
Session output, commands, timestamps, last directory, and execution result SHALL be saved automatically on each command completion, whether visible or hidden, with user-only access. Completion saves SHALL NOT require opening or acknowledging the terminal. Saving SHALL NOT itself end the live shell or mark it archived. The last completed-command snapshot SHALL remain durable while the next command runs; partial output and metadata from that running command SHALL NOT overwrite it. Saved output SHALL be capped at the newest 2,000 rendered rows with foreground/background colors. Searchable command/output content SHALL be limited to retained content, with discarded text removed from indexes. No truncation notice or disclaimer SHALL be shown. Archival SHALL be reported complete only after required transcript data is durable.

#### Scenario: Restart after archive
- **WHEN** a session is archived and the app restarts
- **THEN** its retained colored output (at most the newest 2,000 rendered rows) and metadata remain readable without a shell

### Requirement: Interrupted work and storage failures
After app crash, Force Quit, power loss, or confirmed normal quit during active work, recovery SHALL show the same last successfully saved completed-command state without automatically restarting commands or processes. The interrupted command and its partial output SHALL NOT be included. An idle session whose completion save succeeded SHALL recover its full retained output. Interrupted saves SHALL preserve the previous complete snapshot. Recovery guarantees SHALL depend on successful durable completion, not merely the arrival of a command-completion event. Metadata and file cleanup SHALL be recoverable after interruption.

A failed command-completion, idle-hide, or quit save SHALL show the same error-popup presentation, visible even when the terminal is hidden. The previous durable save SHALL remain intact and current bounded output SHALL remain available for retry. A failed archive write SHALL retain a still-live session. If explicit exit has already ended the shell, retain its transcript and recovery state for retry and delay replacement until saving succeeds.

#### Scenario: Interrupt the next command
- **WHEN** command A has been durably saved and command B is running when the app crashes, is Force Quit, loses power, or is normally quit after confirmation
- **THEN** recovery contains the retained session through A, excludes B and its partial output, and starts no historical work

#### Scenario: Force Quit while idle
- **WHEN** the latest command-completion save succeeded and the app is Force Quit while idle
- **THEN** the entire retained completed-command state remains recoverable

#### Scenario: Interrupted completion write
- **WHEN** abrupt termination interrupts a new completion save
- **THEN** recovery uses a complete committed snapshot rather than a partial or corrupted write

#### Scenario: Hidden completion save fails
- **WHEN** saving a command that completed while hidden fails
- **THEN** an error popup appears without requiring the user to open the terminal, the shell remains alive, and its bounded output is retained for retry

#### Scenario: Hide or quit save fails
- **WHEN** a required idle-hide or quit save fails
- **THEN** the same error-popup presentation appears, previous durable output remains intact, and a still-live session is not silently discarded

### Requirement: Immediate archival on explicit session exit
When exit ends the app-owned session shell, the app SHALL immediately archive the ended logical session, including final output and applicable metadata, before starting a fresh terminal session in the same popup. Popup visibility SHALL be preserved. Archival SHALL NOT wait for dismissal or a timeout and SHALL NOT be blocked by Keep idle, Star, draft grace, or any other retention flag. The replacement SHALL have a new session identity and default flags. Star SHALL retain its deletion protection on the ended archive when that feature is available.

#### Scenario: Exit and replace immediately
- **WHEN** exit ends the session shell
- **THEN** its final output is durably archived immediately and a fresh session starts without another popup activation

#### Scenario: Exit archival fails
- **WHEN** the shell has exited but its archive write fails
- **THEN** its transcript and recovery state remain available, an error is shown, and replacement waits for successful archival retry

### Requirement: Archive eligibility and exclusion of empty sessions
The app SHALL NOT create an empty archive through any path, including New session, History selection, Reopen last, shell exit, quit, or recovery. Eligibility SHALL require completed-command state, previously retained history from a reopened archive, or a reliably captured nonempty idle draft saved with its cursor under the draft grace or archive-switching contract. A draft-only session SHALL qualify without a completed command. Draft presence alone without reliable capture SHALL NOT authorize retirement. A completed command SHALL remain eligible even when it produced no output, since its command and execution result are retained. A fresh session with no completed command SHALL NOT become eligible because it has a prompt, startup output, metadata, or partial output from its first running command. Empty-title checks, screen-content checks, and archived/live flags alone SHALL NOT determine eligibility.

When an ineligible fresh session is retired after any required confirmation, it SHALL be discarded without an archive. Its unused checkpoint SHALL NOT survive as a history item or be recreated by pending writes or subsequent recovery, including when recovery has already changed that checkpoint's archival flag. Pending saves of already completed commands SHALL be resolved before deciding which completed state to preserve. These rules SHALL NOT erase previously retained history from a reopened archive.

#### Scenario: Replace an untouched session repeatedly
- **WHEN** the user presses New session on an untouched fresh session without completed commands or a draft, including repeatedly
- **THEN** a fresh shell replaces it without creating any archive entry or durable archive snapshot
- **AND** the complete History contents remain unchanged

#### Scenario: First running command has produced output
- **WHEN** the user confirms retiring a fresh session while its first command is still running, including through New session or opening an old archive
- **THEN** the session is discarded without an archive even if the command has produced visible partial output
- **AND** its command metadata, partial output, and shutdown output are not retained

#### Scenario: Empty checkpoint must not become recovered history
- **WHEN** an unused checkpoint exists after hiding, quitting, or an interrupted session and it contains no completed-command state, retained history, or durably captured eligible draft
- **THEN** recovery does not promote it into a history item
- **AND** disposing of its source removes the unused checkpoint even if its archival flag has already changed, without a pending write recreating it

#### Scenario: Completed command prints no output
- **WHEN** a command completes without printing output and its session is archived
- **THEN** its completed command and execution result make it eligible for archival

#### Scenario: Reopened history survives an interrupted first new command
- **WHEN** a session with retained historical content is reopened and its first new command is interrupted by a confirmed retirement
- **THEN** the previously retained history is preserved under the same logical identity
- **AND** the interrupted new command and its partial and shutdown output are excluded

#### Scenario: Draft-only timeout creates history
- **WHEN** a fresh safely idle session with no completed commands reaches its five-minute hidden-draft timeout with reliable nonempty text and cursor capture
- **THEN** one History item retains the draft, cursor, directory, and bounded output before the shell ends

#### Scenario: Switch from a draft-only source
- **WHEN** the user proceeds with switching from a safely idle fresh session containing a reliably captured nonempty draft
- **THEN** the draft and cursor make the source eligible and are durably saved before the selected archive opens

#### Scenario: Recover committed draft-only history
- **WHEN** the app restarts after a draft-only archive was durably committed
- **THEN** recovery retains that History item and its draft and cursor without starting a shell or executing input

### Requirement: Fresh-shell continuation
Activating an archive SHALL display its retained colored output directly above a usable fresh zsh prompt in the saved working directory within one continuous terminal surface. Saved and new output SHALL share scrolling and selection without separate panes or pane labels, duplicated idle prompts, or unused-screen gaps. The app SHALL NOT rerun old commands or require restoration of old variables or processes. Further commands SHALL extend the same logical session. Subsequent archiving SHALL atomically replace that same history entry with the newest 2,000 rendered rows across retained old and new output, preserving colors. It SHALL update the last-executed-command title, archival timestamp, and applicable expiry deadline without creating a duplicate item or retaining a separately accessible old version. On successful commit, the original archive and superseded snapshot SHALL be removed immediately and the updated archive SHALL appear at the top of History using its new archive time. Interrupted file cleanup SHALL be recoverable without exposing an old version. Existing star protection SHALL be preserved; when expiry is introduced, rearchiving an unstarred session SHALL start a new seven-day period. A failed save SHALL retain the previous durable entry and retryable current work until replacement succeeds.

#### Scenario: Continue package maintenance
- **WHEN** a user reopens archived brew update output and runs brew upgrade
- **THEN** the saved update output and fresh upgrade output are viewable in the same continuous terminal and their newest combined 2,000 rows replace the same history entry on archival

#### Scenario: Saved directory no longer exists
- **WHEN** an archive's saved directory is unavailable
- **THEN** the shell starts in the user's home directory and the popup explains the fallback while retaining the old output

#### Scenario: Repeated reopening replaces the same entry
- **WHEN** a session is reopened, used, and archived repeatedly
- **THEN** exactly one history entry exists for its logical identity with its latest retained output, title, archival time, and applicable expiry
- **AND** the original archive and superseded snapshot are removed immediately after successful replacement, with interrupted cleanup recoverable
- **AND** the updated archive appears at the top by its new archive time

#### Scenario: Rearchive without executing another command
- **WHEN** a history item is reopened and archived again without executing another command
- **THEN** its previous title and retained output are preserved
- **AND** its archive time is updated and the same logical item moves to the top of History without creating a duplicate

### Requirement: Recoverable fresh-shell startup failure
If a selected transcript loads successfully but its fresh shell fails to start, the app SHALL preserve the displayed historical output, the selected durable archive, and any committed source archive. It SHALL show the startup error and offer retry. Retrying SHALL NOT duplicate history entries, append another copy of the retained transcript, or replay historical commands.

#### Scenario: Retry after shell launch failure
- **WHEN** an archive loads but its fresh shell cannot start
- **THEN** the saved output remains visible, durable archives remain intact, and an error with a retry option is shown
- **WHEN** a subsequent retry starts the shell successfully
- **THEN** a usable fresh prompt appears after one copy of the retained output without duplicate history entries or execution of historical commands

### Requirement: Last-command titles
Each session SHALL use its most recently executed command as its title, updating on each execution. The interface SHALL truncate long titles with an ellipsis and provide the full saved command on hover. An unsubmitted draft SHALL NOT replace a previously executed command title. A live session before execution MAY display Untitled session, but that placeholder SHALL NOT cause an empty archive to be created.

#### Scenario: Long command
- **WHEN** the last executed command exceeds row width
- **THEN** the row shows a truncated title and hover reveals its complete command

### Requirement: Atomic archived draft and cursor preservation
When archiving a reliably captured idle draft through timeout or archive activation, the app SHALL save draft text, cursor position, directory, and bounded colored output as one committed logical state with user-only access. Multiline and pasted input SHALL retain its text and editable cursor position. Failed or interrupted writes SHALL preserve the previous complete durable state and retryable live work. Opening the archive SHALL restore its draft and cursor only after a fresh editable prompt is ready, without submitting input, executing it, or duplicating the draft in restored output. Existing archives without draft metadata SHALL continue to open normally. A draft SHALL NOT replace a previously executed command title or be recorded as an executed command.

#### Scenario: Restore a multiline draft
- **WHEN** an archive containing multiline or pasted draft text and a cursor in the middle is reopened
- **THEN** a fresh shell receives that text as editable input with the saved cursor, without executing any line

#### Scenario: Interrupted draft commit
- **WHEN** interruption occurs while saving output and draft metadata
- **THEN** recovery exposes a complete committed generation rather than output paired with partial or mismatched draft metadata

#### Scenario: Open an older archive
- **WHEN** a retained archive has no draft metadata
- **THEN** its output opens normally above a fresh prompt with no draft inserted

### Requirement: Durable session transcripts
Archives SHALL persist commands, output, last working directory, star state, execution result, timestamps, and any saved draft across app restarts. Expired or Recently deleted sessions SHALL NOT appear in ordinary history or Reopen last.

#### Scenario: Inspect after restart
- **WHEN** the app restarts with an unexpired archive
- **THEN** its saved commands and output remain available without a resident shell

### Requirement: Star preserves archive eligibility rules
Star SHALL protect eligible saved content without making an untouched empty session archive-eligible. An empty session with Star enabled SHALL NOT create an empty History or Reopen last entry merely because it is replaced, retired, or recovered. Reopening eligible content SHALL preserve its Star state.

#### Scenario: Replace an untouched starred session
- **WHEN** an untouched session with no completed command, retained history, or reliable nonempty idle draft is starred and replaced
- **THEN** no empty History entry is created and Reopen last remains unchanged
