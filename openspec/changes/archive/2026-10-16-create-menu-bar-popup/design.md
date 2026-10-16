## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 01; the current repository contains planning only. Assume predecessor increments are implemented and archived before this design is applied.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, surviving app quit with jobs running, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use Swift and AppKit NSStatusItem/NSPopover in an accessory app

Use Swift and AppKit NSStatusItem/NSPopover in an accessory app. A Swift package holds testable core code; a small bundle target hosts AppKit. This gives explicit focus and dismissal control; a browser runtime would add unnecessary overhead.

### 2. Select and document the deployment target from the installed toolchain

Select and document the deployment target from the installed toolchain. Keep popup routing independent of a terminal renderer. Register shortcuts through a replaceable native adapter; report conflicts instead of silently accepting a nonworking binding. Choose dimensions, icon, and a conflict-checked default during implementation.

## Risks / Trade-offs

- [Focus and shortcut conflicts] -> Verify icon, keyboard, outside click, restart, and another app holding the same shortcut on the target Mac.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
