## ADDED Requirements

### Requirement: Close without saving
For an unstarred session, Close without saving SHALL terminate its owned work and discard the session transcript without creating an archive or Recently deleted entry. For starred active sessions this action SHALL be disabled and greyed out.

#### Scenario: Discard unstarred work
- **WHEN** the user invokes Close without saving on an unstarred session
- **THEN** its shell and owned programs end and no saved transcript remains for that session
