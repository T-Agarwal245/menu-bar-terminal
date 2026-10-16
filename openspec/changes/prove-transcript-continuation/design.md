## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 04; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Build the proof against the pinned terminal adapter and real fresh zsh backend, using fixture chunks and size events before production archive storage

Build the proof against the pinned terminal adapter and real fresh zsh backend, using fixture chunks and size events before production archive storage. Reuse this adapter in archive activation.

### 2. Reconstruct old screen/output state offline with effects disabled and persist compatible styled chunks/checkpoints

Reconstruct old screen/output state offline with effects disabled and persist compatible styled chunks/checkpoints. Compose history and live output into one scrollable surface with continuous selection. Do not feed old bytes to a live emulator that can reply to the PTY.

### 3. Treat adapter suitability as a gate: demonstrate virtualization, prompt separation, copy, and resize before persistence integration

Treat adapter suitability as a gate: demonstrate virtualization, prompt separation, copy, and resize before persistence integration. If the pinned component cannot meet the contract, record the failed cases and revise the adapter plan before dependent changes; do not quietly substitute a separate read-only pane.

## Risks / Trade-offs

- [The terminal component cannot virtualize history] -> Use reproducible large fixtures and record evidence before integration.
- [Replay executes historical effects] -> Use adversarial control-sequence fixtures and observe PTY writes, clipboard, and requests.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
