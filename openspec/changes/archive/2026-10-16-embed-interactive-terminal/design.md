## Context

See proposal.md for motivation, prerequisites, and the completion demonstration. This is increment 02; the popup foundation is implemented and archived. Assume predecessor increments are implemented and archived before this design is applied.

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

### 4. Separate dismissal from terminal input and shell exit

Escape is terminal input and never dismisses the popup. During shortcut recording it only cancels recording. Remove the popup Close button, Escape-to-close handling, and corresponding help text. The icon opens the popup; clicking it while already open does not dismiss it. Only an outside click or the configured shortcut dismisses the popup. Focus the terminal on opening and after shortcut recording. When exit actually ends the app-owned session shell, drain remaining PTY output, reap the shell, and immediately create a fresh session with new session identity in the same popup without changing visibility. Do not restart for exit from a nested shell or an exit rejected by zsh while the session shell remains alive. App shutdown must not trigger replacement. Durable exit-triggered archival is added in persist-session-transcripts.

### 5. Route standard clipboard actions through the responder chain

Install a native Edit menu with Copy, Paste, and Select All actions targeting the focused responder. Command–V and Edit > Paste must invoke SwiftTerm’s paste action rather than sending a literal key to zsh. Preserve SwiftTerm’s Unicode, multiline text, and bracketed-paste behavior. Verify the actual menu key-equivalent path against a foreground program, including after hiding/reopening and after shell replacement; calling the paste method directly is insufficient regression coverage.

## Risks / Trade-offs

- [Terminal library compatibility] -> Pin the exact dependency and record toolchain compatibility.
- [Hidden output and startup behavior] -> Exercise verbose output, aliases, custom prompts, resize, and reopen on the target Mac.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.
