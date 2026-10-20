## ADDED Requirements

### Requirement: Recoverable individual deletion
Individual manual Delete SHALL move an unexpired, unstarred archive eligible for deletion to Recently deleted and assign a permanent-deletion deadline 30 minutes after that action. An archive at or beyond its ordinary expiry SHALL instead be permanently removed immediately without entering Recently deleted, including when a stale manual Delete action is received. Until the recovery deadline, users SHALL be able to restore the archive or delete it immediately. Restore SHALL retain the transcript and restore ordinary eligibility; the recovery interval SHALL pause its remaining ordinary retention so it is not restored already expired. Restore SHALL preserve the original archive ordering timestamp and return the item to its original position relative to other archive timestamps without opening it or changing the current terminal, running work, or draft.

#### Scenario: Recovery window
- **WHEN** an archive is deleted at 10:00
- **THEN** it can be restored or immediately purged before 10:30, and is permanently deleted at 10:30 or on the next eligible cleanup

#### Scenario: Restore near expiry
- **WHEN** an archive with one hour of retention remaining is restored after ten minutes in Recently deleted
- **THEN** it returns to history with one hour of retention remaining

#### Scenario: Expired archive cannot enter recovery
- **WHEN** an archive reaches its ordinary expiry, including before a stale manual Delete action is processed
- **THEN** it is permanently removed immediately without a recovery entry
- **AND** it cannot be restored through Recently deleted

#### Scenario: Restore preserves ordering and current work
- **WHEN** an archive is restored before its recovery deadline while another terminal session has running work or an idle draft
- **THEN** the restored archive keeps its original archive timestamp and corresponding History position
- **AND** it is not opened and the current terminal, running work, and draft remain unchanged

#### Scenario: Recovery deadline reached
- **WHEN** Restore is requested at or after the recovery deadline
- **THEN** the archive is permanently removed and cannot return to ordinary History

### Requirement: Recently deleted section
Recently deleted SHALL be an expandable section, collapsed by default, at the top of History showing its count. Delete all SHALL be available while collapsed and SHALL permanently delete only archives in that section, leaving ordinary archives untouched. The entire section SHALL be hidden when empty. Recovery entries SHALL NOT appear in ordinary History or Reopen last and SHALL NOT be opened as archives until restored. Archives in recovery SHALL NOT expose a Star control or accept Star changes, including stale actions initiated before deletion.

#### Scenario: Collapsed recovery section
- **WHEN** three archives are in Recently deleted
- **THEN** the collapsed section shows a count of three and an accessible Delete all action
- **WHEN** all three are restored, purged, or expire
- **THEN** the section disappears

#### Scenario: Delete all recovery entries only
- **WHEN** the user selects Delete all in Recently deleted while ordinary starred and unstarred archives also exist
- **THEN** only the recovery entries are permanently removed
- **AND** ordinary archives remain unchanged

#### Scenario: Recovery entries cannot be starred or opened
- **WHEN** an archive is in Recently deleted
- **THEN** its recovery row has no Star control and attempts to change its Star state are rejected
- **AND** it is absent from ordinary History and Reopen last, and stale activation actions cannot open it

### Requirement: Bulk archive deletion
History SHALL provide Delete all archives with a Move to Recently deleted option defaulted to off each time the action is presented. The action SHALL affect all unexpired, unstarred ordinary archives eligible for deletion, respecting active-session protection and leaving existing recovery entries unchanged. Starred archives SHALL always be spared. Expired ordinary archives SHALL be permanently removed without recovery. With the option off, affected archives SHALL be permanently removed immediately; with it on, they SHALL receive a common 30-minute recovery deadline from the bulk action time, with each archive's remaining ordinary retention paused individually. The interface SHALL clearly state which outcome is selected.

#### Scenario: Default bulk deletion
- **WHEN** the user chooses Delete all archives without enabling recovery
- **THEN** all eligible unexpired, unstarred ordinary archives are permanently removed and starred archives remain
- **AND** existing recovery entries retain their contents and recovery deadlines

#### Scenario: Recoverable bulk deletion
- **WHEN** the user enables Move to Recently deleted and executes Delete all archives
- **THEN** affected unstarred archives enter Recently deleted for 30 minutes and starred archives remain untouched
- **AND** they share the same recovery deadline while retaining their individual remaining ordinary retention
- **AND** expired ordinary archives are permanently removed without recovery and existing recovery deadlines are unchanged

#### Scenario: Bulk recovery option resets
- **WHEN** the user presents Delete all archives again after previously enabling Move to Recently deleted
- **THEN** the option is off and the interface clearly states that the selected outcome is permanent deletion
