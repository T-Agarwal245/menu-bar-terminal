## ADDED Requirements

### Requirement: New session control
The terminal popup SHALL expose an accessible button labeled New session. Replacement SHALL keep the popup open and focus the fresh terminal. Outside-click dismissal SHALL NOT invoke this action.

#### Scenario: Start fresh from the popup
- **WHEN** the user selects New session and replacement succeeds
- **THEN** the same popup displays and focuses a fresh terminal without restarting the app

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
