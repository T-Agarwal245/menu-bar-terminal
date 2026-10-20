## ADDED Requirements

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
