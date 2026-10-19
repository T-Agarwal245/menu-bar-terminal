## ADDED Requirements

### Requirement: Archive eligibility and exclusion of empty sessions
The app SHALL NOT create an empty archive through any path, including New session, History selection, Reopen last, manual archival, shell exit, quit, or recovery. Eligibility SHALL require completed-command state or previously retained history from a reopened archive. A completed command SHALL remain eligible even when it produced no output, since its command and execution result are retained. A fresh session with no completed command SHALL NOT become eligible because it has a prompt, startup output, a draft, metadata, or partial output from its first running command. Empty-title checks, screen-content checks, and archived/live flags alone SHALL NOT determine eligibility.

When an ineligible fresh session is retired after any required confirmation, it SHALL be discarded without an archive. Its unused checkpoint SHALL NOT survive as a history item or be recreated by pending writes or subsequent recovery, including when recovery has already changed that checkpoint's archival flag. Pending saves of already completed commands SHALL be resolved before deciding which completed state to preserve. These rules SHALL NOT erase previously retained history from a reopened archive.

#### Scenario: Replace an untouched session repeatedly
- **WHEN** the user presses New session on a fresh session without completed commands, including repeatedly
- **THEN** a fresh shell replaces it without creating any archive entry or durable archive snapshot
- **AND** the complete History contents remain unchanged

#### Scenario: First running command has produced output
- **WHEN** the user confirms retiring a fresh session while its first command is still running, including through New session or opening an old archive
- **THEN** the session is discarded without an archive even if the command has produced visible partial output
- **AND** its command metadata, partial output, and shutdown output are not retained

#### Scenario: Empty checkpoint must not become recovered history
- **WHEN** an unused checkpoint exists after hiding, quitting, or an interrupted session and it contains no completed-command state or retained history
- **THEN** recovery does not promote it into a history item
- **AND** disposing of its source removes the unused checkpoint even if its archival flag has already changed, without a pending write recreating it

#### Scenario: Completed command prints no output
- **WHEN** a command completes without printing output and its session is archived
- **THEN** its completed command and execution result make it eligible for archival

#### Scenario: Reopened history survives an interrupted first new command
- **WHEN** a session with retained historical content is reopened and its first new command is interrupted by a confirmed retirement
- **THEN** the previously retained history is preserved under the same logical identity
- **AND** the interrupted new command and its partial and shutdown output are excluded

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

### Requirement: Manual archive action
Before automatic idle archival is introduced, the user SHALL be able to archive a safely idle session explicitly. The action SHALL retain running, uncertain, or unsubmitted-draft sessions, and SHALL report write failures without losing current work. It SHALL obey archive eligibility and SHALL NOT create an archive for a safely idle session without completed work or retained history.

#### Scenario: Save current idle work
- **WHEN** the user archives an idle session after executing a command
- **THEN** its output is saved, its shell ends, and a fresh session can be opened

#### Scenario: Explicitly archive an unused idle session
- **WHEN** the user requests archival at an untouched idle prompt without completed work or retained history
- **THEN** no empty history entry or archive snapshot is created
