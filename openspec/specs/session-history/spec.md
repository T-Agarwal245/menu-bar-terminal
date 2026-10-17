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
