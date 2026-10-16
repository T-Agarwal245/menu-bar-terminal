# Graph Report - menu_bar_terminal  (2026-10-16)

## Corpus Check
- 112 files · ~54,101 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 970 nodes · 1273 edges · 96 communities (80 shown, 16 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 96 edges (avg confidence: 0.81)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c397a77b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Shortcut
- add-archive-deletion-recovery/tasks.md
- TerminalCore
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- Decisions
- MODIFIED Requirements
- openspec-explore/SKILL.md
- ADDED Requirements
- AppController
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- add-archive-deletion-recovery/design.md
- add-history-and-session-reopening/design.md
- ADDED Requirements
- add-history-search-and-export/design.md
- add-stars-and-archive-expiry/design.md
- ADDED Requirements
- automate-idle-session-lifecycle/design.md
- PopupViewController
- persist-session-transcripts/design.md
- preserve-drafts-and-grace-period/design.md
- prove-transcript-continuation/design.md
- Requirement: Normal quit confirmation
- verify-and-package-menu-bar-terminal/design.md
- add-archive-deletion-recovery/proposal.md
- add-history-and-session-reopening/proposal.md
- add-history-search-and-export/proposal.md
- add-stars-and-archive-expiry/proposal.md
- automate-idle-session-lifecycle/proposal.md
- Requirement: Menu bar popup access
- Requirement: Native popup foundation
- Requirements
- persist-session-transcripts/proposal.md
- preserve-drafts-and-grace-period/proposal.md
- prove-transcript-continuation/proposal.md
- 2026-10-16-track-shell-jobs-and-ownership/design.md
- 2026-10-16-track-shell-jobs-and-ownership/proposal.md
- verify-and-package-menu-bar-terminal/proposal.md
- original-build-menu-bar-terminal/tasks.md
- 2026-10-16-create-menu-bar-popup/design.md
- Requirement: Menu bar popup access
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- Requirement: Recent archive and in-place history navigation
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- Decisions
- ADDED Requirements
- ADDED Requirements
- build-app.sh
- measure-idle.c
- Package.swift
- planning/README.md
- TerminalAdapter
- Menu bar terminal implementation roadmap
- Popup foundation verification
- add-stars-and-archive-expiry/tasks.md
- 2026-10-16-create-menu-bar-popup/proposal.md
- 2026-10-16-create-menu-bar-popup/tasks.md
- persist-session-transcripts/tasks.md
- automate-idle-session-lifecycle/tasks.md
- 2026-10-16-track-shell-jobs-and-ownership/tasks.md
- TerminalSession
- check-popup.sh
- verify-and-package-menu-bar-terminal/tasks.md
- PTYSupport.c
- AGENTS.md
- add-history-and-session-reopening/tasks.md
- add-history-search-and-export/tasks.md
- Decisions
- preserve-drafts-and-grace-period/tasks.md
- prove-transcript-continuation/tasks.md
- add-new-session-action/proposal.md
- Requirement: Explicit new session replacement
- 2026-10-16-embed-interactive-terminal/proposal.md
- Requirements
- ADDED Requirements
- Requirement: Save before New session replacement
- Requirement: Integrated popup action confirmations

## God Nodes (most connected - your core abstractions)
1. `AppController` - 43 edges
2. `TerminalAdapter` - 43 edges
3. `TerminalSession` - 38 edges
4. `PopupViewController` - 31 edges
5. `Shortcut` - 27 edges
6. `runChecks()` - 20 edges
7. `HotKeyRegistrar` - 14 edges
8. `ShortcutCoordinator` - 13 edges
9. `ShortcutRecorder` - 12 edges
10. `ShortcutPreferences` - 12 edges

## Surprising Connections (you probably didn't know these)
- `runChecks()` --calls--> `HotKeyRegistrar`  [INFERRED]
  Sources/PopupChecks/main.swift → Sources/PopupUI/HotKeyRegistrar.swift
- `runChecks()` --calls--> `Shortcut`  [INFERRED]
  Sources/PopupChecks/main.swift → Sources/TerminalCore/Shortcut.swift
- `AppController` --calls--> `PopupViewController`  [INFERRED]
  Sources/PopupUI/AppController.swift → Sources/PopupUI/PopupViewController.swift
- `AppController` --calls--> `TerminalAdapter`  [INFERRED]
  Sources/PopupUI/AppController.swift → Sources/PopupUI/TerminalAdapter.swift
- `TerminalAdapter` --calls--> `TerminalSession`  [INFERRED]
  Sources/PopupUI/TerminalAdapter.swift → Sources/TerminalCore/TerminalSession.swift

## Import Cycles
- None detected.

## Communities (96 total, 16 thin omitted)

### Community 0 - "Shortcut"
Cohesion: 0.08
Nodes (28): AnyObject, Codable, EventHandlerRef, EventHotKeyRef, Foundation, LocalizedError, OSType, UserDefaults (+20 more)

### Community 2 - "TerminalCore"
Cohesion: 0.17
Nodes (9): AppKit, Carbon, Darwin, OSLog, PopupUI, PTYSupport, SwiftTerm, TerminalCore (+1 more)

### Community 3 - "ADDED Requirements"
Cohesion: 0.09
Nodes (21): ADDED Requirements, Purpose, Requirement: Application quit, Requirement: Archive switching safety, Requirement: Close without saving, Requirement: Draft grace period and restoration, Requirement: Hidden command lifetime, Requirement: Idle dismissal (+13 more)

### Community 4 - "ADDED Requirements"
Cohesion: 0.12
Nodes (16): ADDED Requirements, Purpose, Requirement: Bulk archive deletion, Requirement: Recently deleted section, Requirement: Recoverable individual deletion, Requirement: Seven-day archive expiry, Requirement: Star and unstar deadline reset, Requirement: Starred deletion protection (+8 more)

### Community 5 - "ADDED Requirements"
Cohesion: 0.14
Nodes (13): ADDED Requirements, Purpose, Requirement: Expanded archive details, Requirement: Menu bar popup access, Requirement: Recent archive and in-place history navigation, Requirement: Status and unread completion, Requirement: Terminal layout and session controls, Scenario: Hidden command completes (+5 more)

### Community 6 - "Decisions"
Cohesion: 0.15
Nodes (12): 1. Native application with isolated terminal adapter, 2. One session owner independent of visibility, 3. Scoped zsh integration and job ownership, 4. Transcript continuation without executing historical output, 5. Local storage and deadline scheduling, 6. Lightweight UI and status, Context, Decisions (+4 more)

### Community 7 - "MODIFIED Requirements"
Cohesion: 0.13
Nodes (14): ADDED Requirements, MODIFIED Requirements, Requirement: Archive switching safety, Requirement: Conservative draft retention before capture, Requirement: Conservative initial archive activation, Requirement: Draft grace period and restoration, Requirement: Explicit exit bypasses draft grace, Scenario: Draft capture becomes uncertain (+6 more)

### Community 8 - "openspec-explore/SKILL.md"
Cohesion: 0.17
Nodes (11): Check for context, Ending Discovery, Guardrails, Handling Different Entry Points, OpenSpec Awareness, Planning a Change, The Stance, What You Don't Have To Do (+3 more)

### Community 9 - "ADDED Requirements"
Cohesion: 0.17
Nodes (11): ADDED Requirements, Purpose, Requirement: Durable session transcripts, Requirement: Fresh-shell continuation, Requirement: Last-command titles, Requirement: Search and output access, Scenario: Continue package maintenance, Scenario: Find a training result (+3 more)

### Community 10 - "AppController"
Cohesion: 0.08
Nodes (36): CoreGraphics, Never, NSApplication, NSApplicationDelegate, NSObject, NSPopoverDelegate, NSRunningApplication, NSStatusItem (+28 more)

### Community 11 - "ADDED Requirements"
Cohesion: 0.18
Nodes (10): ADDED Requirements, Purpose, Requirement: Bounded output handling, Requirement: Consolidated deadlines and event-driven activity, Requirement: Measured idle efficiency, Requirement: No per-archive running work, Scenario: Hundreds of archives, Scenario: Lifecycle resource verification (+2 more)

### Community 12 - "ADDED Requirements"
Cohesion: 0.15
Nodes (12): ADDED Requirements, Requirement: Conservative draft retention before capture, Requirement: Explicit exit overrides retention, Requirement: Hidden command lifetime, Requirement: Idle dismissal, Requirement: Keep idle, Scenario: Command is waiting silently, Scenario: Continue after hidden completion (+4 more)

### Community 13 - "ADDED Requirements"
Cohesion: 0.20
Nodes (9): ADDED Requirements, Requirement: Bulk archive deletion, Requirement: Recently deleted section, Requirement: Recoverable individual deletion, Scenario: Collapsed recovery section, Scenario: Default bulk deletion, Scenario: Recoverable bulk deletion, Scenario: Recovery window (+1 more)

### Community 14 - "add-archive-deletion-recovery/design.md"
Cohesion: 0.22
Nodes (8): 1. Replace temporary individual permanent deletion with an atomic move to Recently deleted, 2. Add recovery deadlines to the existing single nearest-deadline service, 3. Show a collapsed Recently deleted section at the top with count and Delete all, hiding it when empty, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 15 - "add-history-and-session-reopening/design.md"
Cohesion: 0.22
Nodes (8): 1. Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time, 2. Use the adapter proven earlier to combine old chunks and fresh-shell startup output in one scrollable surface, 3. Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 16 - "ADDED Requirements"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Requirement: Fresh-shell continuation, Requirement: Last-command titles, Requirement: Manual archive action, Scenario: Continue package maintenance, Scenario: Long command, Scenario: Save current idle work, Scenario: Saved directory no longer exists

### Community 17 - "add-history-search-and-export/design.md"
Cohesion: 0.22
Nodes (8): 1. Use SQLite full-text search over incrementally extracted text and paginated metadata/results, 2. Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars, 3. Stream full transcript copy/export from stored text/chunks, combining prior and current segments, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 18 - "add-stars-and-archive-expiry/design.md"
Cohesion: 0.20
Nodes (9): 1. Store star and expiry state in SQLite and revalidate inside destructive transactions, 2. Extend the existing deadline service to the nearest indexed archive or draft deadline, 3. Add Star and overflow Close without saving with protection checked at action time, 4. Preserve Star through exit archival, Context, Decisions, Goals / Non-Goals, Migration Plan (+1 more)

### Community 19 - "ADDED Requirements"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Purpose, Requirement: Seven-day archive expiry, Requirement: Star and unstar deadline reset, Requirement: Starred deletion protection, Scenario: Attempt protected deletion, Scenario: Automatic expiry, Scenario: Unstar an old archive

### Community 20 - "automate-idle-session-lifecycle/design.md"
Cohesion: 0.20
Nodes (9): 1. Serialize shell events, visibility, persistence outcomes, and activation through one session owner, 2. Process shell-start and command-start events before destructive handling, 3. Hidden completion retains the shell until its terminal is opened and later dismissed idle, 4. Keep explicit exit separate from dismissal, Context, Decisions, Goals / Non-Goals, Migration Plan (+1 more)

### Community 21 - "PopupViewController"
Cohesion: 0.12
Nodes (12): NSButton, NSViewController, PopupViewController, .isConfirming, ShortcutRecorder, .acceptsFirstResponder, Any, Bool (+4 more)

### Community 22 - "persist-session-transcripts/design.md"
Cohesion: 0.18
Nodes (10): 1. Use versioned SQLite metadata and full-text-search-ready text extraction with per-session append-only transcript/event chunks in Application Support, 2. Transactionally mark an archive complete after its output flush succeeds, 3. Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files, 4. Archive explicit exit before replacing the session, Context, Decisions, Goals / Non-Goals, Migration Plan (+2 more)

### Community 23 - "preserve-drafts-and-grace-period/design.md"
Cohesion: 0.20
Nodes (9): 1. Use additive ZLE hooks/widgets to capture BUFFER and cursor, including multiline/paste, without rewriting the user configuration or replacing existing widget behavior, 2. Persist draft and cursor with the same transcript transaction, 3. Replace the temporary always-retain draft contract with the precise grace behavior, 4. Cancel grace on explicit session exit, Context, Decisions, Goals / Non-Goals, Migration Plan (+1 more)

### Community 24 - "prove-transcript-continuation/design.md"
Cohesion: 0.22
Nodes (8): 1. Build the proof against the pinned terminal adapter and real fresh zsh backend, using fixture chunks and size events before production archive storage, 2. Reconstruct old screen/output state offline with effects disabled and persist compatible styled chunks/checkpoints, 3. Treat adapter suitability as a gate: demonstrate virtualization, prompt separation, copy, and resize before persistence integration, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 25 - "Requirement: Normal quit confirmation"
Cohesion: 0.12
Nodes (16): ADDED Requirements, Requirement: Application quit, Requirement: Command metadata and uncertain state, Requirement: Normal quit confirmation, Requirement: Structured shell activity, Scenario: Activity changes before idle shutdown, Scenario: Backgrounding alone, Scenario: Cancel quitting (+8 more)

### Community 26 - "verify-and-package-menu-bar-terminal/design.md"
Cohesion: 0.22
Nodes (8): 1. Reuse meaningful integration tests from earlier changes rather than delaying all correctness checks until release, 2. Measure idle CPU, wakeups, resident memory, child processes, and recovery after repeated sessions separately from retained-shell and noisy-command costs, 3. Package a local build only; no distribution service, Apple-account requirement, cloud sync, signing enrollment, or installation-time data deletion is introduced, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 27 - "add-archive-deletion-recovery/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 28 - "add-history-and-session-reopening/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 29 - "add-history-search-and-export/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 30 - "add-stars-and-archive-expiry/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 31 - "automate-idle-session-lifecycle/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 32 - "Requirement: Menu bar popup access"
Cohesion: 0.13
Nodes (14): menu-bar-interface Specification, Purpose, Requirement: Configurable popup shortcut, Requirement: Menu bar popup access, Requirement: Native popup foundation, Requirements, Scenario: Activate immediately after launch, Scenario: Cancel shortcut recording (+6 more)

### Community 33 - "Requirement: Native popup foundation"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Purpose, Requirement: Configurable popup shortcut, Requirement: Native popup foundation, Scenario: Activate immediately after launch, Scenario: Open from another application, Scenario: Toggle placeholder popup, Scenario: Use saved shortcut

### Community 34 - "Requirements"
Cohesion: 0.07
Nodes (27): Purpose, Requirement: Application quit, Requirement: Command metadata and uncertain state, Requirement: Interactive terminal input and resize, Requirement: Normal quit confirmation, Requirement: Replace an explicitly exited session, Requirement: Structured shell activity, Requirement: User zsh configuration (+19 more)

### Community 35 - "persist-session-transcripts/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 36 - "preserve-drafts-and-grace-period/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 37 - "prove-transcript-continuation/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 38 - "2026-10-16-track-shell-jobs-and-ownership/design.md"
Cohesion: 0.18
Nodes (10): 1. Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes, 2. Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name, 3. Match normal macOS Terminal shutdown semantics and respect explicit detachment, 4. Route every normal quit request through one confirmation gate, Context, Decisions, Dismissal and immediate successor, Goals / Non-Goals (+2 more)

### Community 39 - "2026-10-16-track-shell-jobs-and-ownership/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 40 - "verify-and-package-menu-bar-terminal/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 41 - "original-build-menu-bar-terminal/tasks.md"
Cohesion: 0.29
Nodes (6): 1. Native foundation and terminal feasibility, 2. Shell integration and lifecycle core, 3. Durable transcripts and continuation, 4. Retention and deletion, 5. Menu bar popup and history, 6. End-to-end and resource acceptance

### Community 42 - "2026-10-16-create-menu-bar-popup/design.md"
Cohesion: 0.25
Nodes (7): 1. Use Swift and AppKit NSStatusItem/NSPopover in an accessory app, 2. Select and document the deployment target from the installed toolchain, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 43 - "Requirement: Menu bar popup access"
Cohesion: 0.17
Nodes (11): ADDED Requirements, MODIFIED Requirements, Requirement: Menu bar popup access, Requirement: Native popup foundation, Scenario: Activate immediately after launch, Scenario: Cancel shortcut recording, Scenario: Click the already-open icon, Scenario: Escape remains terminal input (+3 more)

### Community 44 - "ADDED Requirements"
Cohesion: 0.17
Nodes (11): ADDED Requirements, Purpose, Requirement: Interactive terminal input and resize, Requirement: Replace an explicitly exited session, Requirement: User zsh configuration, Scenario: Exit a nested shell, Scenario: Exit the session shell, Scenario: Interact across dismissal (+3 more)

### Community 45 - "ADDED Requirements"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Purpose, Requirement: Incremental continuation surface, Requirement: Safe historical rendering, Scenario: Historical control sequence, Scenario: Large history fixture

### Community 46 - "ADDED Requirements"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Requirement: Immediate archival on explicit session exit, Requirement: Incremental durable session storage, Requirement: Interrupted work and storage failures, Scenario: Archive cannot be written, Scenario: Exit and replace immediately, Scenario: Exit archival fails, Scenario: Restart after archive

### Community 47 - "Requirement: Recent archive and in-place history navigation"
Cohesion: 0.40
Nodes (4): ADDED Requirements, Requirement: Recent archive and in-place history navigation, Scenario: Navigate history, Scenario: No archive exists

### Community 48 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Conservative initial archive activation, Scenario: Switch safely

### Community 49 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Expanded archive details, Scenario: Inspect archive deadline

### Community 50 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Bounded output handling, Scenario: Verbose hidden training job

### Community 51 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Search and output access, Scenario: Find a training result

### Community 52 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Terminal layout and session controls, Scenario: Inspect controls after reopening

### Community 53 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Consolidated deadlines and event-driven activity, Scenario: Sleep across deadlines

### Community 54 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Durable session transcripts, Scenario: Inspect after restart

### Community 55 - "ADDED Requirements"
Cohesion: 0.33
Nodes (5): ADDED Requirements, Requirement: Close without saving, Requirement: Explicit exit preserves archive protection, Scenario: Discard unstarred work, Scenario: Exit a starred retained session

### Community 56 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Status and unread completion, Scenario: Hidden command completes

### Community 57 - "Decisions"
Cohesion: 0.18
Nodes (10): 1. Pin SwiftTerm behind a terminal adapter and use a native PTY backend, 2. Launch interactive zsh using an app-scoped startup shim that preserves normal startup order and ZDOTDIR without editing user files, 3. Retain sessions conservatively on dismissal at this stage; automatic archive/disposal awaits storage and reliable job tracking, 4. Separate dismissal from terminal input and shell exit, 5. Route standard clipboard actions through the responder chain, Context, Decisions, Goals / Non-Goals (+2 more)

### Community 58 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Bounded transcript persistence, Scenario: Large output persistence

### Community 59 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Measured idle efficiency, Scenario: Lifecycle resource verification

### Community 68 - "planning/README.md"
Cohesion: 0.25
Nodes (6): Capabilities, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 69 - "TerminalAdapter"
Cohesion: 0.09
Nodes (18): ArraySlice, Color, CursorStyle, Double, Bool, Int, MainActor, NSView (+10 more)

### Community 70 - "Menu bar terminal implementation roadmap"
Cohesion: 0.33
Nodes (6): Design decisions carried forward, How to use the series, Menu bar terminal implementation roadmap, Ordered changes, Original requirement coverage, Original task coverage

### Community 71 - "Popup foundation verification"
Cohesion: 0.05
Nodes (29): Menu Bar Terminal — Kanban, Status guide, Behavior and implementation, Evidence, Inline confirmation follow-up, New session verification, Pre-storage boundary, Automated verification (+21 more)

### Community 73 - "2026-10-16-create-menu-bar-popup/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 78 - "TerminalSession"
Cohesion: 0.07
Nodes (39): DispatchSourceProcess, DispatchSourceRead, DispatchSourceWrite, DispatchWorkItem, Duration, Equatable, Sendable, CommandRecord (+31 more)

### Community 81 - "PTYSupport.c"
Cohesion: 0.44
Nodes (8): pid_t, terminal_hangup_paused_job(), terminal_process_alive(), terminal_process_identity(), terminal_process_stopped(), terminal_same_session(), terminal_shutdown(), terminal_spawn()

### Community 85 - "Decisions"
Cohesion: 0.18
Nodes (10): Confirm potentially destructive replacement, Context, Decisions, Goals / Non-Goals, Integrate popup confirmations into the popup UI, Migration Plan, Reuse terminal shutdown semantics, Risks / Trade-offs (+2 more)

### Community 89 - "add-new-session-action/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 90 - "Requirement: Explicit new session replacement"
Cohesion: 0.18
Nodes (10): ADDED Requirements, Requirement: Explicit new session replacement, Scenario: Cancel replacement, Scenario: Cancel replacement with an unsubmitted draft, Scenario: Confirm replacement of running work, Scenario: Confirm replacement with an unsubmitted draft, Scenario: Hide active work, Scenario: Replace idle session (+2 more)

### Community 91 - "2026-10-16-embed-interactive-terminal/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 92 - "Requirements"
Cohesion: 0.25
Nodes (7): Purpose, Requirement: Hidden output draining, Requirement: No per-archive running work, Requirements, resource-management Specification, Scenario: Hundreds of archives, Scenario: Noisy hidden command

### Community 93 - "ADDED Requirements"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Purpose, Requirement: Hidden output draining, Requirement: No per-archive running work, Scenario: Hundreds of archives, Scenario: Noisy hidden command

### Community 94 - "Requirement: Save before New session replacement"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Requirement: Save before New session replacement, Scenario: Final archival failure, Scenario: Save confirmed active session, Scenario: Save idle session, Scenario: Storage failure

### Community 95 - "Requirement: Integrated popup action confirmations"
Cohesion: 0.25
Nodes (7): ADDED Requirements, Requirement: Integrated popup action confirmations, Requirement: New session control, Scenario: Cancel inline New session, Scenario: Confirm popup Quit, Scenario: Quit using Command–Q, Scenario: Start fresh from the popup

## Knowledge Gaps
- **437 isolated node(s):** `PackageDescription`, `CoreGraphics`, `.acceptsFirstResponder`, `.isConfirming`, `SwiftTerm` (+432 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TerminalAdapter` connect `TerminalAdapter` to `AppController`, `TerminalCore`, `PopupViewController`, `TerminalSession`?**
  _High betweenness centrality (0.036) - this node is a cross-community bridge._
- **Why does `AppController` connect `AppController` to `Shortcut`, `TerminalCore`, `TerminalAdapter`, `PopupViewController`?**
  _High betweenness centrality (0.027) - this node is a cross-community bridge._
- **Why does `TerminalSession` connect `TerminalSession` to `TerminalCore`, `TerminalAdapter`?**
  _High betweenness centrality (0.026) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `AppController` (e.g. with `PopupViewController` and `TerminalAdapter`) actually correct?**
  _`AppController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalAdapter` (e.g. with `AppController` and `TerminalSession`) actually correct?**
  _`TerminalAdapter` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 3 inferred relationships involving `TerminalSession` (e.g. with `TerminalAdapter` and `.testHomeStartupAndRepeatedShutdownReapsShellAndForegroundJob()`) actually correct?**
  _`TerminalSession` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `CoreGraphics`, `.acceptsFirstResponder` to the rest of the system?**
  _437 weakly-connected nodes found - possible documentation gaps or missing edges._