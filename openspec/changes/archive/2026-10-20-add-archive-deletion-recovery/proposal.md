## Why

Permanent individual deletion offers no recovery, and archives cannot be managed in bulk. Add the complete protected deletion workflow.

## What Changes

- Individual delete offers 30-minute recovery, Recently deleted supports restore/purge, and bulk deletion defaults to permanent while sparing stars.
- Expired archives are permanently removed without recovery. Delete all archives affects only unexpired, unstarred ordinary archives; Recently deleted's Delete all purges only that section.
- Archives in recovery cannot be starred. Restore preserves the original archive ordering timestamp and remaining retention without opening the archive or disturbing the current terminal.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **11 of 13**. Prerequisite `add-stars-and-archive-expiry` is implemented and archived.

Completion demonstration: Individual delete offers 30-minute recovery, Recently deleted supports restore/purge, and bulk deletion defaults to permanent while sparing stars.

See [the series roadmap](../../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `archive-retention`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Implementation affects the existing native macOS app's transcript storage, persistence layer, shared deadline scheduling, History UI, tests, and verification documentation. Build on the existing archive-retention and session-history contracts, transactional deletion protection, and retryable snapshot cleanup. Preserve kitty and user shell configuration.
