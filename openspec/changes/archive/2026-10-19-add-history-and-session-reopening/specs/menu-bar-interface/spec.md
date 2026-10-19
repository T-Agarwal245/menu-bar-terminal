## ADDED Requirements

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
- **THEN** the popup asks for confirmation before discarding that input
- **WHEN** the user cancels
- **THEN** History closes and the current terminal returns with its shell and typed input intact
- **WHEN** the user confirms
- **THEN** the selected history item opens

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
