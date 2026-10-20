## ADDED Requirements

### Requirement: Close without saving
For an unstarred session, Close without saving SHALL terminate its owned work and discard the session transcript without creating an archive or Recently deleted entry. For starred active sessions this action SHALL be disabled and greyed out. Protection SHALL be rechecked transactionally at action time; stale actions SHALL NOT discard starred content. For a resumed unstarred session, discard SHALL remove the entire logical transcript, including prior saved segments.

#### Scenario: Discard unstarred work
- **WHEN** the user invokes Close without saving on an unstarred session
- **THEN** its shell and owned programs end and no saved transcript remains for that session

### Requirement: Explicit exit preserves archive protection
Explicit session-shell exit SHALL immediately archive the ended logical session regardless of Star, Keep idle, grace, or any other retention flag, then start a fresh session with default flags. The ended archive SHALL preserve its Star state and follow the normal archive expiry policy. This transition SHALL NOT be treated as Close without saving or dismiss the popup.

#### Scenario: Exit a starred retained session
- **WHEN** exit ends a session shell with Star and Keep idle enabled
- **THEN** the session is immediately archived with Star preserved and no expiry, and the replacement starts with Star and Keep idle off
