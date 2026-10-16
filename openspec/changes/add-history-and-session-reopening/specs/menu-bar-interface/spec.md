## ADDED Requirements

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
