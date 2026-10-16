## ADDED Requirements

### Requirement: Terminal layout and session controls
The terminal view SHALL show Keep idle and Star toggles, an overflow action menu containing Close without saving, and a compact working-directory label. Toggle state SHALL persist for the current session. Close without saving SHALL be greyed out for a starred session. This session action SHALL NOT dismiss the popup; there SHALL be no separate popup Close button, and Escape SHALL never dismiss the popup.

#### Scenario: Inspect controls after reopening
- **WHEN** the user reopens a live session whose Keep idle and Star toggles are enabled
- **THEN** both toggles visibly remain enabled and Close without saving is disabled
