## Context

The app already replaces an explicitly exited shell. This change follows activity/ownership tracking and precedes transcript continuation and storage. It spans popup controls and session coordination, so replacement races require an explicit design.

## Goals / Non-Goals

**Goals:** One serialized replacement path, safe confirmation, and a focused fresh shell without restarting the app.

**Non-Goals:** Multiple live sessions, automatic idle dismissal, or introducing storage ahead of its increment.

## Decisions

### Use the existing session owner for explicit replacement

Route the button through a single replacement coordinator rather than constructing a second live session in the UI. Suppress automatic exit replacement while intentional shutdown is in progress, then create exactly one fresh identity. Keep the popup visible; disable duplicate requests until the transition finishes. If launch fails, show a retryable error rather than claiming success.

### Integrate popup confirmations into the popup UI

New session and the popup Quit control show an inline confirmation panel within the popup, rather than an NSAlert. Cancel is focused by default and restores terminal focus; outside-click or shortcut dismissal cancels the pending action without stopping work. Approval remains bound to the original session identity. Command–Q and application-menu termination retain the native quit dialog, including when the popup is hidden. An inline Quit approval authorizes only its original identity and must not open a second native dialog. Complete asynchronous terminal teardown before requesting final AppKit termination so nested event-loop processing cannot defer descriptor cleanup.

### Confirm potentially destructive replacement

Reliably idle sessions replace immediately. Running, waiting, background, suspended, or uncertain states require confirmation. Recheck identity and activity immediately before stopping: a newly active session requires confirmation even if the initial click saw idle state. A confirmation must not authorize replacement of a different session. An unsubmitted or uncertain draft also requires confirmation before discarding text; this is a protective extension of the uncertain-state policy.

### Reuse terminal shutdown semantics

Use the predecessor's verified attached-job cleanup, grace period, and explicit-detachment protections rather than recursive historical descendant killing. Clicking outside only hides the popup and must never enter this path.

### Stage archival with transcript persistence

Ship without an archival claim or a new storage dependency. The persist-session-transcripts increment must extend this action to durably save prior output before irreversible replacement. Save failure retains the current session and offers retry; after confirmed active shutdown, drain and commit final output before starting the fresh shell. Preserve recovery state if final archival fails after the old shell has exited.

## Risks / Trade-offs

- [Double replacement from exit callbacks] -> Serialize explicit and automatic replacement through the session owner.
- [Activity changes during confirmation] -> Revalidate session identity and state before committing replacement.
- [Output loss before storage] -> Do not advertise archival; integrate save-before-replacement in the persistence increment.

## Migration Plan

Implement and archive after track-shell-jobs-and-ownership, before prove-transcript-continuation. No data migration is needed. Verify idle, waiting, background, cancellation, detachment, and duplicate-click paths. A rollback is an app rebuild.

The inline confirmation SHALL use a compact floating menu-style prompt anchored above the clicked footer button. The running terminal SHALL remain visible, attached, and unobscured, with its dimensions unchanged while confirmation is pending.

Use native regular Liquid Glass for the floating confirmation on macOS 26 and newer, with static glass for legibility. Earlier supported systems retain a translucent popover-material fallback.

Glass readability refinement: use the regular glass material to diffuse background text, keep the surface static, remove the covering tooltip, and suppress heavy button focus rings while preserving keyboard focus and accessibility help.

Both floating confirmation menus use the heading “Will terminate all tasks.” Width follows the heading’s intrinsic width plus horizontal padding; action rows use the short labels “Quit” and “New session” so they do not widen the menu.
