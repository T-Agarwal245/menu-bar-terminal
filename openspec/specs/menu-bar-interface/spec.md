# menu-bar-interface Specification

## Purpose

Provide a compact menu bar terminal with direct access to recent work and history without ordinary terminal windows.

## Requirements

### Requirement: Native popup foundation
The app SHALL provide a menu bar icon and an anchored popup without a Dock entry or ordinary window. Icon activation SHALL open the popup without closing an already open popup; outside clicks SHALL dismiss it. An opening request during startup SHALL open the popup once ready without another activation. Opening from another active app SHALL give the terminal keyboard focus.

#### Scenario: Toggle placeholder popup
- **WHEN** the user clicks the menu bar icon and then clicks outside
- **THEN** the popup opens, receives focus, and dismisses without leaving an ordinary window

#### Scenario: Activate immediately after launch
- **WHEN** the user clicks the icon or invokes the registered shortcut before initial menu bar setup has completed
- **THEN** that request opens the popup once presentation is possible, without requiring another activation

#### Scenario: Open from another application
- **WHEN** another application has focus and the user activates the popup
- **THEN** the popup appears and receives keyboard focus without requiring the menu bar app to have been active beforehand

### Requirement: Configurable popup shortcut
The app SHALL offer a configurable global keyboard shortcut to toggle its popup, persist the choice across launches, and explain registration conflicts.

#### Scenario: Use saved shortcut
- **WHEN** the user configures an available shortcut, restarts the app, and invokes it
- **THEN** the popup toggles using the saved shortcut

### Requirement: Menu bar popup access
The app SHALL present a terminal popup anchored to its menu bar icon without an ordinary standalone terminal window or Dock entry. Clicking the icon SHALL open the popup without closing an already open popup. A configurable global keyboard shortcut SHALL toggle it. Only clicking outside or invoking that shortcut SHALL dismiss it according to session lifecycle rules. Escape SHALL NOT dismiss it in any context, and there SHALL be no popup Close button. Escape SHALL reach the focused terminal program; during shortcut recording it SHALL cancel recording while leaving the popup open.

#### Scenario: Toggle popup
- **WHEN** the user invokes the icon or configured shortcut while the popup is hidden
- **THEN** the popup opens and gives keyboard focus to the terminal
- **WHEN** the user invokes the shortcut again or clicks outside
- **THEN** the popup dismisses without unconditionally terminating its session

#### Scenario: Escape remains terminal input
- **WHEN** the terminal has focus and the user presses Escape
- **THEN** the terminal receives Escape and the popup stays open

#### Scenario: Cancel shortcut recording
- **WHEN** the user presses Escape during shortcut recording
- **THEN** recording stops and the popup stays open

#### Scenario: Click the already-open icon
- **WHEN** the popup is open and the user clicks its menu bar icon
- **THEN** the popup remains open

### Requirement: New session control
The terminal popup SHALL expose an accessible button labeled New session. The popup SHALL NOT expose a separate Archive session button or explicit archive action. New session SHALL be the sole explicit action for saving eligible completed work and replacing the current shell, following its existing confirmation and draft-discard rules. Automatic dismissal and History switching SHALL retain their separate lifecycle behavior. Replacement SHALL keep the popup open and focus the fresh terminal. Outside-click dismissal SHALL NOT invoke this action.

#### Scenario: Start fresh from the popup
- **WHEN** the user selects New session and replacement succeeds
- **THEN** the same popup displays and focuses a fresh terminal without restarting the app

#### Scenario: No separate archive control
- **WHEN** the user opens the terminal popup
- **THEN** New session is available and no Archive session button is shown
- **AND** New session saves eligible completed work before replacement under the session lifecycle rules

### Requirement: Integrated popup action confirmations
Confirmation for New session and the popup Quit control SHALL appear inside the popup UI without a separate dialog box. The inline confirmation SHALL use a compact floating menu-style prompt anchored above the clicked footer button. The running terminal SHALL remain visible, attached, and unobscured, with its dimensions unchanged while confirmation is pending. Cancel SHALL be focused initially and restore terminal focus. Dismissing the popup SHALL cancel a pending inline action without stopping work. Command–Q and application-menu Quit SHALL retain native quit confirmation when work requires confirmation. Inline approval SHALL apply only to the original session identity.

#### Scenario: Cancel inline New session
- **WHEN** the user requests New session with work or a draft present
- **THEN** confirmation appears within the popup
- **WHEN** the user cancels or dismisses the popup
- **THEN** the original session and draft remain intact

#### Scenario: Confirm popup Quit
- **WHEN** the user selects popup Quit with active or uncertain work
- **THEN** confirmation appears within the popup and no work stops before approval
- **WHEN** the user approves
- **THEN** orderly shutdown proceeds without a second dialog

#### Scenario: Quit using Command–Q
- **WHEN** the user presses Command–Q with work requiring confirmation
- **THEN** a native quit confirmation dialog appears, even if an inline action was pending

### Requirement: Recent archive and in-place history navigation
The terminal view SHALL place a one-click Reopen last action immediately above History at the bottom. Reopen last SHALL target the most recently archived eligible session. History SHALL replace the popup contents without enlarging it, and Back SHALL return to the terminal without activating an archive. History SHALL present a scrollable list without pagination, ordered by archive time with the newest first. The 2,000-rendered-row limit SHALL apply to each saved transcript. Rearchiving an opened item SHALL replace its original entry and place the updated item at the top. Only one terminal SHALL be open at a time and archival SHALL be serialized; no additional ordering tie-breaker is required. Both History selection and Reopen last SHALL obey the same lifecycle confirmation, target-loading, and archive eligibility rules. History and Reopen last SHALL never expose an empty archive created by replacing, retiring, or recovering an unused session.

#### Scenario: Navigate history
- **WHEN** the user selects History
- **THEN** a session list replaces the terminal within the same popup dimensions
- **WHEN** the user selects Back
- **THEN** the current terminal returns without altering its shell or draft

#### Scenario: No archive exists
- **WHEN** there are no eligible archives
- **THEN** Reopen last is disabled and History presents an empty state

#### Scenario: Confirm before switching away from an unfinished command
- **WHEN** the user selects a history item while the current prompt contains unsubmitted input
- **THEN** the popup asks for confirmation explaining that a reliably captured idle draft and its cursor will be saved before switching
- **WHEN** the user cancels
- **THEN** History closes and the current terminal returns with its shell and typed input intact
- **WHEN** the user confirms
- **THEN** the idle source draft and cursor are durably saved with its retained output and directory before the selected history item opens
- **AND** a reliably captured nonempty draft qualifies even if no command has completed

#### Scenario: Rearchived item moves to the top
- **WHEN** an older history item is opened and successfully rearchived
- **THEN** its original entry is immediately replaced by the updated archive at the top of History
- **AND** all other items remain ordered by their archive times

#### Scenario: Reopen last during active work
- **WHEN** the user selects Reopen last during an active task and the target archive loads successfully
- **THEN** the popup asks for confirmation and explains that the task will stop and only the last successfully saved completed-command state will be retained
- **WHEN** the user cancels
- **THEN** the current terminal and task remain unchanged

#### Scenario: Empty session replacement leaves History unchanged
- **WHEN** the user replaces an untouched session with New session, or confirms replacing a fresh session whose first command is still running
- **THEN** History gains no empty or Untitled session entry
- **AND** Reopen last continues to target the most recent eligible archive, or remains disabled if none exists

### Requirement: Status and unread completion
The menu bar icon SHALL distinguish running, successful completion, failed completion, and Keep idle. The popup SHALL provide corresponding text status rather than relying only on colour. Completion while hidden SHALL remain unread until that terminal session is opened; viewing History alone SHALL NOT acknowledge it. Running or completion status SHALL remain distinguishable when Keep idle is also enabled.

#### Scenario: Hidden command completes
- **WHEN** a hidden command returns a nonzero exit status
- **THEN** the icon indicates failed unread completion and the shell remains alive
- **WHEN** the user opens its terminal
- **THEN** the completion is acknowledged and its result remains readable

#### Scenario: Keep idle enabled after a save failure
- **WHEN** the user cancels a failed dismissal and enables Keep idle through the error popup
- **THEN** the terminal remains hidden and the menu bar icon indicates Keep idle
- **AND** running or unread completion status remains distinguishable when applicable

#### Scenario: History does not acknowledge completion
- **WHEN** the user views History without opening the terminal of a hidden completed session
- **THEN** its completion remains unread
- **AND** History browsing alone does not cancel a pending dismissal retirement

### Requirement: Terminal layout and session controls
The terminal view SHALL show Keep idle and Star toggles, an overflow action menu containing Close without saving, and a compact working-directory label. Toggle state SHALL persist for the current session. Close without saving SHALL be greyed out for a starred session. This session action SHALL NOT dismiss the popup; there SHALL be no separate popup Close button, and Escape SHALL never dismiss the popup.

#### Scenario: Inspect controls after reopening
- **WHEN** the user reopens a live session whose Keep idle and Star toggles are enabled
- **THEN** both toggles visibly remain enabled and Close without saving is disabled

### Requirement: History Star controls and ordering
Every History item SHALL expose an accessible Star toggle reflecting its persistent state. Starring SHALL immediately protect the item and cancel expiry; unstarring SHALL start a fresh 168-hour period. Neither action SHALL change its History position or archive ordering timestamp. Successfully rearchiving an opened item SHALL move it to the top.

#### Scenario: Star an item in History
- **WHEN** the user stars an unstarred History item
- **THEN** its Star state is shown immediately, expiry is canceled, and Delete is disabled
- **AND** its History position remains unchanged across refresh and restart

#### Scenario: Unstar and rearchive
- **WHEN** the user unstars a History item
- **THEN** its expiry becomes 168 hours from that action without moving the item
- **WHEN** the user later opens and successfully rearchives it
- **THEN** the same item moves to the top with a fresh 168-hour period
