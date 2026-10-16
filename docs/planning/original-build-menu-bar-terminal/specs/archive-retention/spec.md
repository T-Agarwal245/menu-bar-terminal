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

### Requirement: Recoverable individual deletion
Individual manual Delete SHALL move an unstarred archive to Recently deleted and assign a permanent-deletion deadline 30 minutes after that action. Until the deadline, users SHALL be able to restore it or delete it immediately. Restore SHALL retain the transcript and restore ordinary eligibility; the recovery interval SHALL pause its remaining ordinary retention so it is not restored already expired.

#### Scenario: Recovery window
- **WHEN** an archive is deleted at 10:00
- **THEN** it can be restored or immediately purged before 10:30, and is permanently deleted at 10:30 or on the next eligible cleanup

#### Scenario: Restore near expiry
- **WHEN** an archive with one hour of retention remaining is restored after ten minutes in Recently deleted
- **THEN** it returns to history with one hour of retention remaining

### Requirement: Recently deleted section
Recently deleted SHALL be an expandable section at the top of History showing its count. Delete all SHALL be available while collapsed and SHALL permanently delete its contents. The entire section SHALL be hidden when empty.

#### Scenario: Collapsed recovery section
- **WHEN** three archives are in Recently deleted
- **THEN** the collapsed section shows a count of three and an accessible Delete all action
- **WHEN** all three are restored, purged, or expire
- **THEN** the section disappears

### Requirement: Bulk archive deletion
History SHALL provide Delete all archives with a Move to Recently deleted option defaulted to off each time the action is presented. Starred archives SHALL always be spared. With the option off, affected archives SHALL be permanently removed immediately; with it on, they SHALL receive a 30-minute recovery window from the bulk action time. The interface SHALL clearly state which outcome is selected.

#### Scenario: Default bulk deletion
- **WHEN** the user chooses Delete all archives without enabling recovery
- **THEN** all eligible unstarred archives are permanently removed and starred archives remain

#### Scenario: Recoverable bulk deletion
- **WHEN** the user enables Move to Recently deleted and executes Delete all archives
- **THEN** affected unstarred archives enter Recently deleted for 30 minutes and starred archives remain untouched
