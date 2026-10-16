## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 02; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Pin SwiftTerm behind a terminal adapter and use a native PTY backend

Pin SwiftTerm behind a terminal adapter and use a native PTY backend. Keep the session owner outside the popup view so detaching the view cannot terminate work.

### 2. Launch interactive zsh using an app-scoped startup shim that preserves normal startup order and ZDOTDIR without editing user files

Launch interactive zsh using an app-scoped startup shim that preserves normal startup order and ZDOTDIR without editing user files. Use asynchronous PTY reads, explicit resize, input, and child-exit events. Suspend rendering while hidden, not PTY draining.

### 3. Retain sessions conservatively on dismissal at this stage; automatic archive/disposal awaits storage and reliable job tracking

Retain sessions conservatively on dismissal at this stage; automatic archive/disposal awaits storage and reliable job tracking. Basic shutdown must close/reap the shell and known foreground group; the next change must validate the full descendant ownership contract before broader use.

## Risks / Trade-offs

- [Terminal library compatibility] -> Pin the exact dependency and record toolchain compatibility.
- [Hidden output and startup behavior] -> Exercise verbose output, aliases, custom prompts, resize, and reopen on the target Mac.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
