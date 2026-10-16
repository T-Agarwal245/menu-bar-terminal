## Why

Automatic disposal cannot safely depend on visible output or a prompt. Establish trustworthy job state and ownership before lifecycle automation.

## What Changes

- Commands, exit results, directories, and uncertain job state are observable, and quit cleans up attached shell jobs using normal terminal hangup behavior, while allowing explicitly detached work to continue and leaving unrelated terminals untouched.
- Normal Quit, including Cmd–Q, asks before stopping active or uncertain work; cancellation preserves the app and session. Reliably idle sessions quit without confirmation. Force Quit cannot guarantee cleanup.
- Complete only the requirements and tasks in this change; later roadmap features remain deferred.

## Dependencies and completion

Sequence: **03 of 13**. Implement and archive prerequisites first: `embed-interactive-terminal`

Completion demonstration: Commands, exit results, directories, and uncertain job state are observable, and quit cleans up attached shell jobs using normal terminal hangup behavior, while allowing explicitly detached work to continue and leaving unrelated terminals untouched.

See [the series roadmap](../../../../docs/planning/README.md) for ordering and original-scope coverage. Dependencies are documented here; OpenSpec artifact readiness does not enforce cross-change ordering.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `terminal-session-lifecycle`: Extend the capability supplied by earlier changes with the requirements in this delta.

## Impact

Implementation affects the existing native macOS app, shell integration, lifecycle tests, and build/run documentation. Later increments consume the resulting activity and shutdown behavior; reconcile their deltas after archival. Preserve kitty and user shell configuration.
