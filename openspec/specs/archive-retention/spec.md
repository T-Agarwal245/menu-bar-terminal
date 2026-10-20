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
