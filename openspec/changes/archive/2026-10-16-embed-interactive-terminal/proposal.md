## Why

The popup exists but cannot run commands. Add the smallest usable terminal without automatic session disposal.

## What Changes

- The popup runs interactive zsh, survives hiding, drains noisy output, and shuts down its directly owned session on quit.
- Clipboard text can be pasted with Command–V or Edit > Paste, including Unicode and multiline text, using the terminal program’s bracketed-paste mode when enabled.
- Escape never dismisses the popup; only outside clicks and the configured shortcut dismiss it. Remove the popup Close button and give the terminal initial focus.
- When exit ends the session shell, start a fresh session immediately in the same popup without archiving until durable storage is introduced.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **02 of 12**. Implement and archive prerequisites first: `create-menu-bar-popup`

Completion demonstration: The popup runs interactive zsh, survives hiding, drains noisy output, and shuts down its directly owned session on quit.

See [the series roadmap](../../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

- `resource-management`: Introduce the requirements scoped to this increment.
- `terminal-session-lifecycle`: Introduce the requirements scoped to this increment.

### Modified Capabilities

- `menu-bar-interface`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Implementation affects the local native macOS app, tests, and build/run documentation. The popup foundation is implemented and archived, with a durable menu-bar-interface spec; later capabilities assume earlier changes have been implemented and archived in sequence. Reconcile later deltas with the resulting main specs before applying them. Preserve kitty and user shell configuration.
