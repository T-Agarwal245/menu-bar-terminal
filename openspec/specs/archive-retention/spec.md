# archive-retention Specification

## Purpose

Control local archive retention through persistent stars, fixed expiry deadlines, and protected deletion; recovery and bulk actions follow in a later change.

## Requirements

### Requirement: Seven-day archive expiry
An unstarred session SHALL receive an expiry deadline 168 elapsed hours (604800 seconds) after archival. Starred archives SHALL have no automatic expiry. Expired archives SHALL be permanently removed without entering Recently deleted; overdue cleanup SHALL occur when the app next runs after being closed or asleep.

#### Scenario: Automatic expiry
- **WHEN** an unstarred archive reaches its expiry deadline while the app can execute
- **THEN** its stored transcript and metadata are deleted without a Recently deleted entry

### Requirement: Star and unstar deadline reset
Starring SHALL cancel automatic expiry. Unstarring SHALL set expiry to 168 elapsed hours from that unstarring, irrespective of archive age. Every subsequent unstarring SHALL replace the deadline using that latest time. Reopening an archive SHALL preserve its star state; rearchiving an extended unstarred session SHALL start a new seven-day period.

#### Scenario: Unstar an old archive
- **WHEN** a three-week-old starred archive is unstarred
- **THEN** it remains eligible for another seven days
- **WHEN** it is restarred and later unstarred again
- **THEN** expiry is seven days after the latest unstarring

### Requirement: Starred deletion protection
Individual and bulk archive deletion SHALL spare starred archives. Individual Delete SHALL be disabled and greyed out until the archive is unstarred. Every destructive operation SHALL recheck authoritative Star state transactionally; stale UI actions and pending transcript saves SHALL NOT bypass protection. A starred logical session SHALL NOT be deleted or discarded.

#### Scenario: Attempt protected deletion
- **WHEN** a starred archive is displayed
- **THEN** Delete is disabled and bulk deletion cannot remove it

### Requirement: Existing archive migration grace
The first successful retention migration SHALL assign every existing eligible unstarred archive an expiry of migration time plus 604800 seconds, regardless of archive age. Existing starred archives SHALL remain without expiry. Migration completion and deadlines SHALL commit atomically; subsequent launches or migration retries SHALL NOT restart the period.

#### Scenario: Upgrade with old archives
- **WHEN** retention is first enabled with a three-week-old unstarred archive
- **THEN** that archive receives a full 168-hour period from migration
- **AND** restarting the app does not extend that deadline

### Requirement: Immediate activation expiry protection
After target validation and any required activation confirmation, the target SHALL acquire expiry protection transactionally before source saving or shutdown. Protection SHALL remain through switching and while the logical session is live. A canceled or failed activation SHALL release protection and reconcile the existing deadline. An already removed target SHALL fail activation without changing the source. Rearchiving an unstarred target SHALL start a fresh 168-hour period.

#### Scenario: Reopen just before expiry
- **WHEN** activation of an unexpired archive is accepted just before its deadline
- **THEN** the target is immediately protected before the source changes
- **AND** cleanup cannot expire it during switching or live commands

#### Scenario: Target already removed
- **WHEN** expiry removal commits before activation protection is acquired
- **THEN** activation reports the unavailable target and leaves the source session untouched

#### Scenario: Failed activation releases protection
- **WHEN** activation fails after protection is acquired
- **THEN** protection is released and cleanup rechecks the original expiry deadline

### Requirement: Star survives queued saves
Star changes SHALL apply immediately to the logical session and its queued saves. Transcript saves SHALL preserve the latest authoritative Star state rather than restoring the state captured when a save was queued. A failed Star persistence operation SHALL report an error rather than claim successful protection.

#### Scenario: Older save finishes after starring
- **WHEN** a transcript save queued while unstarred finishes after the session is successfully starred
- **THEN** the session remains starred without expiry and cannot be deleted

### Requirement: Retryable deletion cleanup
Deletion SHALL atomically remove eligible session metadata and record pending snapshot-file cleanup after rechecking protection. Physical cleanup SHALL follow commit and be retryable after failure or interruption. Removed entries SHALL stay absent from History and Reopen last while file cleanup is pending. Cleanup SHALL NOT delete replacement snapshots.

#### Scenario: File removal fails after deletion commits
- **WHEN** metadata deletion commits but snapshot-file removal fails
- **THEN** the item remains absent from ordinary history and its durable cleanup record is retried during reconciliation

#### Scenario: Interruption before deletion commits
- **WHEN** deletion is interrupted before its transaction commits
- **THEN** the existing session metadata and transcript remain recoverable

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
