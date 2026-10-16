## ADDED Requirements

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
