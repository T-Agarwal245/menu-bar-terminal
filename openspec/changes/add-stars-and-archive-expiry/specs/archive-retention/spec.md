## Purpose

Control local archive retention through stars, explicit expiry deadlines, recoverable deletion, and protected bulk actions.

## ADDED Requirements

### Requirement: Seven-day archive expiry
An unstarred session SHALL receive an expiry deadline seven days after archival. Starred archives SHALL have no automatic expiry. Expired archives SHALL be permanently removed without entering Recently deleted; overdue cleanup SHALL occur when the app next runs after being closed or asleep.

#### Scenario: Automatic expiry
- **WHEN** an unstarred archive reaches its expiry deadline while the app can execute
- **THEN** its stored transcript and metadata are deleted without a Recently deleted entry

### Requirement: Star and unstar deadline reset
Starring SHALL cancel automatic expiry. Unstarring SHALL set expiry to seven days from that unstarring, irrespective of archive age. Every subsequent unstarring SHALL replace the deadline using that latest time. Reopening an archive SHALL preserve its star state; rearchiving an extended unstarred session SHALL start a new seven-day period.

#### Scenario: Unstar an old archive
- **WHEN** a three-week-old starred archive is unstarred
- **THEN** it remains eligible for another seven days
- **WHEN** it is restarred and later unstarred again
- **THEN** expiry is seven days after the latest unstarring

### Requirement: Starred deletion protection
Individual and bulk archive deletion SHALL spare starred archives. Individual Delete SHALL be disabled and greyed out until the archive is unstarred.

#### Scenario: Attempt protected deletion
- **WHEN** a starred archive is displayed
- **THEN** Delete is disabled and bulk deletion cannot remove it
