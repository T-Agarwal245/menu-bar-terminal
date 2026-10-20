## Context

See proposal.md for motivation and the completion demonstration. This is increment 11; its prerequisite, stars and archive expiry, is implemented and archived. TranscriptStore already provides transactional deletion protection and retryable snapshot cleanup. SessionPersistence serializes storage work, and the shared nearest-deadline scheduler handles archive expiry and draft grace. The History UI currently offers permanent individual deletion.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Replace temporary individual permanent deletion with an atomic move to Recently deleted

Replace temporary individual permanent deletion with an atomic move to Recently deleted. Record deletedAt, deleteAfter, and remaining ordinary retention; restore resumes that remaining duration. Expiry bypasses recovery, and starred entries cannot enter it.

Recheck ordinary expiry, star state, and active-session protection in the deletion transaction. An archive at or beyond its ordinary expiry is permanently removed immediately through the existing retryable cleanup path, never placed in recovery. Pause ordinary retention only for an unexpired archive that successfully enters recovery. Reusing ordinary expiry as the recovery deadline would lose the remaining duration, so store these values separately.

Recovery state is authoritative: exclude these entries from ordinary History, Reopen last, and archive activation. Hide Star controls for recovery entries and reject Star changes in storage, including stale actions; an old save must not clear recovery state or return the entry to ordinary history.

### 2. Add recovery deadlines to the existing single nearest-deadline service

Add recovery deadlines to the existing single nearest-deadline service. Revalidate on restore so elapsed items cannot be resurrected, including before history presentation after sleep.

Restore is a metadata transition: set ordinary expiry to restore time plus captured remaining retention and clear recovery state atomically. Preserve the original archive ordering timestamp, snapshot, and session identity. Return the item to its original position relative to other archive timestamps without activating it, replacing the current shell, or changing current work or draft input. Reusing the archive/rearchive operation would incorrectly reset retention and ordering.

### 3. Show a collapsed Recently deleted section at the top with count and Delete all, hiding it when empty

Show a collapsed Recently deleted section at the top with count and Delete all, hiding it when empty. Bulk ordinary-history deletion resets its recovery option off on each presentation and labels the selected consequence. Recently deleted Delete all purges only that section.

Keep the two bulk scopes distinct. Delete all archives targets only unexpired, unstarred ordinary archives that are not protected by active use; it leaves existing recovery entries unchanged. Expired ordinary entries are permanently cleaned up without recovery. With recovery selected, use one action time for a common 30-minute deadline while capturing each affected item's remaining ordinary retention. Recently deleted's Delete all permanently purges only current recovery entries and leaves ordinary history untouched. Revalidate scope and protection transactionally rather than trusting a displayed list.

## Risks / Trade-offs

- [Bulk actions delete stars or wrong section] -> Revalidate star state and scope inside transactions.
- [Recovery restored after deadline or already expired] -> Controlled clock boundary tests and pause remaining ordinary retention while deleted.
- [Stale Star, activation, or save exposes recovery content] -> Enforce recovery state in storage and ordinary-history queries, not only in UI controls.
- [Restore changes ordering or interrupts work] -> Preserve the archive timestamp and use a metadata-only restore operation; verify with a running command and an idle draft.

## Migration Plan

Extend the existing storage schema with a versioned, additive migration for recovery state, deadlines, and remaining ordinary retention. Preserve existing archives, star state, and ordinary expiry deadlines; do not restart retention on upgrade. Verify restart and interrupted-transition behavior before advancing. Rollback must preserve user output; an older build that cannot read the upgraded schema must fail safely rather than remove data. Archive only after implementation and its acceptance checks pass.
