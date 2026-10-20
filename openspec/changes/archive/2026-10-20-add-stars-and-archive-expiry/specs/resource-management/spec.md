## ADDED Requirements

### Requirement: Consolidated deadlines and event-driven activity
Archive expiry and draft grace periods SHALL use one shared reschedulable scheduler for the nearest eligible deadline, with indexed archive-deadline lookup. There SHALL NOT be a second draft timer, per-archive timers, or polling loops. Recovery deadlines SHALL join the same scheduler when recovery is introduced. Cleanup SHALL process all overdue entries on launch, wake, and scheduled deadline handling. Changes to stars, activation protection, or deletion state SHALL update scheduling without continuous scanning. Deadline timestamps need not be unique; each reconciliation SHALL process all eligible overdue entries before scheduling the next deadline. Cleanup SHALL also reconcile before History is presented.

#### Scenario: Sleep across deadlines
- **WHEN** the Mac wakes after multiple archive and draft deadlines
- **THEN** overdue entries are processed together and the next deadline is scheduled

#### Scenario: Equal deadlines
- **WHEN** multiple eligible archives share the earliest expiry timestamp
- **THEN** one scheduler wakeup processes all overdue eligible archives and schedules the next deadline
