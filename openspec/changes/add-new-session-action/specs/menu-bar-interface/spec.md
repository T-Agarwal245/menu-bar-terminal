## ADDED Requirements

### Requirement: New session control
The terminal popup SHALL expose an accessible button labeled New session. Replacement SHALL keep the popup open and focus the fresh terminal. Outside-click dismissal SHALL NOT invoke this action.

#### Scenario: Start fresh from the popup
- **WHEN** the user selects New session and replacement succeeds
- **THEN** the same popup displays and focuses a fresh terminal without restarting the app
