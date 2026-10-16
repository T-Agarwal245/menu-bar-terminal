## Context

See proposal.md for motivation and completion criteria. The popup and interactive-terminal prerequisites are implemented and archived. TerminalSession owns the native PTY independently of visibility; AppController owns the normal application termination decision. This increment adds shell activity, job observation, and safe shutdown to those existing boundaries.

## Goals / Non-Goals

**Goals:** Deliver this increment's spec contract with a demonstrable completion point and appropriate verification.

**Non-Goals:** Implementing later roadmap changes, restoring old shell variables or processes, providing app-managed persistence for attached jobs across quit, exhaustive tracking or forced termination of explicitly detached descendants, cloud services, or modifying kitty/user shell files. The original full-product plan is historical reference, not extra acceptance scope for this increment.

## Decisions

### 1. Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes

Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes. Preserve existing hooks and original exit status. Serialize activity events through one session owner.

### 2. Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name

Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name. Use shell job information, verified attached process groups, and process-exit notifications; avoid continuous system-wide process scans. Backgrounding with `&` alone does not count as explicit detachment. Revalidate process identity before signaling and reap direct children.

### 3. Match normal macOS Terminal shutdown semantics and respect explicit detachment

After an approved normal quit request, close the terminal session and apply normal terminal/shell hangup behavior to attached foreground, background, and suspended jobs, including hidden and Keep idle sessions. Release the PTY and its read/write sources before awaiting exit, then reap the shell on a background task. Normal application termination waits asynchronously for cleanup rather than blocking the main queue. Allow a bounded grace period for the session shell to exit; any forced cleanup must be limited to verified attached processes and must preserve hangup protection and explicit detachment. Do not recursively kill every historical descendant. Revalidate recorded shell job identities and session membership; a kernel-stopped attached job receives hangup followed by continue so it can terminate, even if the shell snapshot predates its stop notification. Hangup protection remains effective.

Respect shell mechanisms such as `disown`, hangup protection such as `nohup`, and fully daemonized processes. These mechanisms differ: `disown` and `nohup` alone do not remove every dependency on terminal input/output. Test survival using a process that also redirects its standard streams and properly detaches where required. The app must not deliberately terminate such independent work, but does not guarantee survival for a process that still depends on the closed terminal.

Exhaustive detached-descendant tracking is no longer a feasibility gate for this change or dependent automatic-disposal work. A verified independent process does not by itself keep the terminal session non-disposable; uncertain attachment or job state still does. No persistent helper is introduced to keep detached work alive.

### 4. Route every normal quit request through one confirmation gate

Cmd–Q, the application menu Quit action, and the popup Quit button use the same application termination decision before cleanup begins. Active work includes commands waiting for input, foreground/background jobs, and suspended jobs. Starting or uncertain integration also requires confirmation. Reliably idle sessions with no active or uncertain work quit without asking. Cancellation leaves the application, session identity, output, and jobs intact; confirmation proceeds through the bounded terminal shutdown path. A hidden active session still requires confirmation, without terminating work just to show the dialog.

Serialize repeated quit requests so they cannot create competing dialogs or duplicate shutdown. Recheck activity and session identity before an unconfirmed idle quit; newly active or uncertain work must go through confirmation. Scope approval to the current session; a replacement session invalidates stale approval. Do not begin signaling processes or closing terminal descriptors before approval.

Force Quit and abrupt process termination may bypass all application callbacks. Terminal disconnection may stop ordinary jobs, but complete descendant cleanup and a confirmation dialog are not guaranteed. Do not introduce a persistent watchdog to enforce cleanup after Force Quit.

## Risks / Trade-offs

- [Nested shells, exec, or custom hooks obscure attached job state] -> Exercise each explicitly; retain unknown sessions until attached job state can be classified reliably.
- [Cleanup overrides intentional detachment] -> Verify disowned, hangup-protected, and fully detached fixtures; never infer termination authority from historical ancestry alone.
- [Termination affects unrelated terminals] -> Include a separately launched terminal process in shutdown acceptance checks.

## Migration Plan

Implement after the listed prerequisites. Re-read their main specs and the actual source before starting; revise this plan if evidence invalidates its assumptions. Verify this increment before advancing. For data changes use versioned, additive migrations and preserve existing archives; rollback must not delete user output. For pre-storage increments rollback is a local app rebuild. Archive only after implementation and its acceptance checks pass.

## Dismissal and immediate successor

Outside-click dismissal hides the popup and retains the live session, including programs waiting for input; it never means app quit or New session. Automatic idle disposal remains deferred to automate-idle-session-lifecycle. Implement add-new-session-action immediately after this change, before prove-transcript-continuation.
