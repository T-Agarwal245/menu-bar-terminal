## ADDED Requirements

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
