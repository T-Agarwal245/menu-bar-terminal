## Purpose

Provide a compact menu bar terminal with direct access to recent work and history without ordinary terminal windows.

## ADDED Requirements

### Requirement: Menu bar popup access
The app SHALL present a terminal popup anchored to its menu bar icon without an ordinary standalone terminal window or Dock entry. Clicking the icon or a configurable global keyboard shortcut SHALL toggle the popup; clicking outside SHALL dismiss it according to session lifecycle rules.

#### Scenario: Toggle popup
- **WHEN** the user invokes the icon or configured shortcut while the popup is hidden
- **THEN** the popup opens and gives keyboard focus to the terminal
- **WHEN** the user invokes the shortcut again or clicks outside
- **THEN** the popup dismisses without unconditionally terminating its session

### Requirement: Terminal layout and session controls
The terminal view SHALL show Keep idle and Star toggles, an overflow action menu containing Close without saving, and a compact working-directory label. Toggle state SHALL persist for the current session. Close without saving SHALL be greyed out for a starred session.

#### Scenario: Inspect controls after reopening
- **WHEN** the user reopens a live session whose Keep idle and Star toggles are enabled
- **THEN** both toggles visibly remain enabled and Close without saving is disabled

### Requirement: Recent archive and in-place history navigation
The terminal view SHALL place a one-click Reopen last action immediately above History at the bottom. Reopen last SHALL target the most recently archived eligible session. History SHALL replace the popup contents without enlarging it, and Back SHALL return to the terminal without activating an archive. Archive activation SHALL obey lifecycle switching restrictions.

#### Scenario: Navigate history
- **WHEN** the user selects History
- **THEN** a session list replaces the terminal within the same popup dimensions
- **WHEN** the user selects Back
- **THEN** the current terminal returns without altering its shell or draft

#### Scenario: No archive exists
- **WHEN** there are no eligible archives
- **THEN** Reopen last is disabled and History presents an empty state

### Requirement: Status and unread completion
The menu bar icon SHALL distinguish running, successful completion, failed completion, and Keep idle. The popup SHALL provide corresponding text status rather than relying only on colour. Completion while hidden SHALL remain unread until that terminal session is opened; viewing History alone SHALL NOT acknowledge it. Running or completion status SHALL remain distinguishable when Keep idle is also enabled.

#### Scenario: Hidden command completes
- **WHEN** a hidden command returns a nonzero exit status
- **THEN** the icon indicates failed unread completion and the shell remains alive
- **WHEN** the user opens its terminal
- **THEN** the completion is acknowledged and its result remains readable

### Requirement: Expanded archive details
History SHALL offer an expanded archive detail view within the popup. The deletion countdown SHALL appear only in this detail view, not on every history row. Starred archive details SHALL indicate indefinite retention.

#### Scenario: Inspect archive deadline
- **WHEN** the user expands an unstarred archive's details
- **THEN** its remaining retention is shown without executing or reopening that archive
