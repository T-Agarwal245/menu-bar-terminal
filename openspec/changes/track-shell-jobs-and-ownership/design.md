## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 03; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes

Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes. Preserve existing hooks and original exit status. Serialize activity events through one session owner.

### 2. Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name

Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name. Capture ownership from launch and verify descendants across process-group changes. Bound graceful termination, force verified remaining owned processes, and reap children.

### 3. Detached descendants are a feasibility gate: require a demonstrated ownership strategy covering the contract, and stop dependent automatic-disposal work if it fails

Detached descendants are a feasibility gate: require a demonstrated ownership strategy covering the contract, and stop dependent automatic-disposal work if it fails. Do not weaken the promise or kill unrelated processes to make the test pass.

## Risks / Trade-offs

- [Nested shells, exec, detachment, or custom hooks evade tracking] -> Exercise each explicitly; retain unknown sessions and block dependent work until reliable.
- [Termination affects unrelated terminals] -> Include a separately launched terminal process in shutdown acceptance checks.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
