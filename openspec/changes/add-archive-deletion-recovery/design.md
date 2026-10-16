## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 10; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Replace temporary individual permanent deletion with an atomic move to Recently deleted

Replace temporary individual permanent deletion with an atomic move to Recently deleted. Record deletedAt, deleteAfter, and remaining ordinary retention; restore resumes that remaining duration. Expiry bypasses recovery, and starred entries cannot enter it.

### 2. Add recovery deadlines to the existing single nearest-deadline service

Add recovery deadlines to the existing single nearest-deadline service. Revalidate on restore so elapsed items cannot be resurrected, including before history presentation after sleep.

### 3. Show a collapsed Recently deleted section at the top with count and Delete all, hiding it when empty

Show a collapsed Recently deleted section at the top with count and Delete all, hiding it when empty. Bulk ordinary-history deletion resets its recovery option off on each presentation and labels the selected consequence. Recently deleted Delete all purges only that section.

## Risks / Trade-offs

- [Bulk actions delete stars or wrong section] -> Revalidate star state and scope inside transactions.
- [Recovery restored after deadline or already expired] -> Controlled clock boundary tests and pause remaining ordinary retention while deleted.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
