## ADDED Requirements

### Requirement: Consolidated deadlines and event-driven activity
Archive expiry, recovery deletion, and draft grace periods SHALL be managed through recorded deadlines with consolidated scheduling, not one repeating timer per session. Cleanup SHALL process all overdue entries on launch, wake, and scheduled deadline handling. Changes to stars or deletion state SHALL update scheduling without continuous scanning.

#### Scenario: Sleep across deadlines
- **WHEN** the Mac wakes after multiple archive and recovery deadlines
- **THEN** overdue entries are processed together and the next deadline is scheduled
