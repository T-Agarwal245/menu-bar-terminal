## ADDED Requirements

### Requirement: Menu bar popup access
The app SHALL present a terminal popup anchored to its menu bar icon without an ordinary standalone terminal window or Dock entry. Clicking the icon or a configurable global keyboard shortcut SHALL toggle the popup; clicking outside SHALL dismiss it according to session lifecycle rules.

#### Scenario: Toggle popup
- **WHEN** the user invokes the icon or configured shortcut while the popup is hidden
- **THEN** the popup opens and gives keyboard focus to the terminal
- **WHEN** the user invokes the shortcut again or clicks outside
- **THEN** the popup dismisses without unconditionally terminating its session
