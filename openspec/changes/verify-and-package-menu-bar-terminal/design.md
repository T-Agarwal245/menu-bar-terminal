## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 12; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Reuse meaningful integration tests from earlier changes rather than delaying all correctness checks until release

Reuse meaningful integration tests from earlier changes rather than delaying all correctness checks until release. This final step exercises their combined behavior and records target-machine compatibility and resource evidence.

### 2. Measure idle CPU, wakeups, resident memory, child processes, and recovery after repeated sessions separately from retained-shell and noisy-command costs

Measure idle CPU, wakeups, resident memory, child processes, and recovery after repeated sessions separately from retained-shell and noisy-command costs. There is no agreed numeric memory budget: report actual measurements and investigate continuous idle work or growth with archive/output size.

### 3. Package a local build only; no distribution service, Apple-account requirement, cloud sync, signing enrollment, or installation-time data deletion is introduced

Package a local build only; no distribution service, Apple-account requirement, cloud sync, signing enrollment, or installation-time data deletion is introduced. Record the selected macOS/dependency versions and repeat a clean build.

## Risks / Trade-offs

- [Combined lifecycle and deadline races escaped isolated tests] -> Run controlled-clock end-to-end cases and compare metadata with transcript files.
- [Unmeasured resource claims] -> Deliver actual results and unresolved limitations, never invented measurements.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
