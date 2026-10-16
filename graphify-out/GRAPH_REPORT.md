# Graph Report - menu_bar_terminal  (2026-10-16)

## Corpus Check
- 92 files · ~35,923 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 657 nodes · 722 edges · 81 communities (71 shown, 10 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 36 edges (avg confidence: 0.82)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6ea592ca`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Shortcut
- KANBAN.md
- PopupViewController
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- Decisions
- ADDED Requirements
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
- embed-interactive-terminal/design.md
- persist-session-transcripts/design.md
- preserve-drafts-and-grace-period/design.md
- prove-transcript-continuation/design.md
- track-shell-jobs-and-ownership/design.md
- verify-and-package-menu-bar-terminal/design.md
- add-archive-deletion-recovery/proposal.md
- add-history-and-session-reopening/proposal.md
- add-history-search-and-export/proposal.md
- add-stars-and-archive-expiry/proposal.md
- automate-idle-session-lifecycle/proposal.md
- Requirement: Native popup foundation
- Requirement: Native popup foundation
- embed-interactive-terminal/proposal.md
- persist-session-transcripts/proposal.md
- preserve-drafts-and-grace-period/proposal.md
- prove-transcript-continuation/proposal.md
- track-shell-jobs-and-ownership/proposal.md
- ADDED Requirements
- verify-and-package-menu-bar-terminal/proposal.md
- original-build-menu-bar-terminal/tasks.md
- 2026-10-16-create-menu-bar-popup/design.md
- ADDED Requirements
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
- ADDED Requirements
- ADDED Requirements
- ADDED Requirements
- build-app.sh
- measure-idle.c
- Package.swift
- original-build-menu-bar-terminal/proposal.md
- planning/README.md
- Menu bar terminal implementation roadmap
- Popup foundation verification
- add-stars-and-archive-expiry/tasks.md
- 2026-10-16-create-menu-bar-popup/proposal.md
- 2026-10-16-create-menu-bar-popup/tasks.md
- persist-session-transcripts/tasks.md
- automate-idle-session-lifecycle/tasks.md
- track-shell-jobs-and-ownership/tasks.md
- PopupChecks/main.swift
- check-popup.sh
- verify-and-package-menu-bar-terminal/tasks.md

## God Nodes (most connected - your core abstractions)
1. `AppController` - 28 edges
2. `Shortcut` - 27 edges
3. `PopupViewController` - 16 edges
4. `runChecks()` - 15 edges
5. `HotKeyRegistrar` - 14 edges
6. `ShortcutCoordinator` - 13 edges
7. `ShortcutRecorder` - 12 edges
8. `ShortcutPreferences` - 12 edges
9. `ShortcutError` - 11 edges
10. `ShortcutRegistering` - 9 edges

## Surprising Connections (you probably didn't know these)
- `runChecks()` --calls--> `HotKeyRegistrar`  [INFERRED]
  Sources/PopupChecks/main.swift → Sources/PopupUI/HotKeyRegistrar.swift
- `runChecks()` --calls--> `Shortcut`  [INFERRED]
  Sources/PopupChecks/main.swift → Sources/TerminalCore/Shortcut.swift
- `AppController` --calls--> `PopupViewController`  [INFERRED]
  Sources/PopupUI/AppController.swift → Sources/PopupUI/PopupViewController.swift
- `TestRegistrar` --references--> `Shortcut`  [EXTRACTED]
  Tests/TerminalCoreTests/ShortcutTests.swift → Sources/TerminalCore/Shortcut.swift
- `TestRegistrar` --inherits--> `ShortcutRegistering`  [EXTRACTED]
  Tests/TerminalCoreTests/ShortcutTests.swift → Sources/TerminalCore/Shortcut.swift

## Import Cycles
- None detected.

## Communities (81 total, 10 thin omitted)

### Community 0 - "Shortcut"
Cohesion: 0.07
Nodes (33): AnyObject, Codable, Equatable, EventHandlerRef, EventHotKeyRef, Foundation, Int32, LocalizedError (+25 more)

### Community 1 - "KANBAN.md"
Cohesion: 0.13
Nodes (8): Menu Bar Terminal — Kanban, Status guide, 1. Implementation and verification, 1. Implementation and verification, 1. Implementation and verification, 1. Implementation and verification, 1. Implementation and verification, 1. Implementation and verification

### Community 2 - "PopupViewController"
Cohesion: 0.15
Nodes (10): Any, NSButton, NSEvent, NSViewController, PopupViewController, ShortcutRecorder, .acceptsFirstResponder, Bool (+2 more)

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

### Community 7 - "ADDED Requirements"
Cohesion: 0.15
Nodes (12): ADDED Requirements, MODIFIED Requirements, Requirement: Archive switching safety, Requirement: Conservative draft retention before capture, Requirement: Conservative initial archive activation, Requirement: Draft grace period and restoration, Scenario: Draft capture becomes uncertain, Scenario: Resume after timeout (+4 more)

### Community 8 - "openspec-explore/SKILL.md"
Cohesion: 0.17
Nodes (11): Check for context, Ending Discovery, Guardrails, Handling Different Entry Points, OpenSpec Awareness, Planning a Change, The Stance, What You Don't Have To Do (+3 more)

### Community 9 - "ADDED Requirements"
Cohesion: 0.17
Nodes (11): ADDED Requirements, Purpose, Requirement: Durable session transcripts, Requirement: Fresh-shell continuation, Requirement: Last-command titles, Requirement: Search and output access, Scenario: Continue package maintenance, Scenario: Find a training result (+3 more)

### Community 10 - "AppController"
Cohesion: 0.12
Nodes (15): Never, NSApplicationDelegate, NSObject, NSPopoverDelegate, NSRunningApplication, NSStatusItem, CheckDelegate, runChecks() (+7 more)

### Community 11 - "ADDED Requirements"
Cohesion: 0.18
Nodes (10): ADDED Requirements, Purpose, Requirement: Bounded output handling, Requirement: Consolidated deadlines and event-driven activity, Requirement: Measured idle efficiency, Requirement: No per-archive running work, Scenario: Hundreds of archives, Scenario: Lifecycle resource verification (+2 more)

### Community 12 - "ADDED Requirements"
Cohesion: 0.18
Nodes (10): ADDED Requirements, Requirement: Conservative draft retention before capture, Requirement: Hidden command lifetime, Requirement: Idle dismissal, Requirement: Keep idle, Scenario: Command is waiting silently, Scenario: Continue after hidden completion, Scenario: Dismiss unfinished input (+2 more)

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
Cohesion: 0.22
Nodes (8): 1. Store star and expiry state in SQLite and revalidate inside destructive transactions, 2. Extend the existing deadline service to the nearest indexed archive or draft deadline, 3. Add Star and overflow Close without saving with protection checked at action time, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 19 - "ADDED Requirements"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Purpose, Requirement: Seven-day archive expiry, Requirement: Star and unstar deadline reset, Requirement: Starred deletion protection, Scenario: Attempt protected deletion, Scenario: Automatic expiry, Scenario: Unstar an old archive

### Community 20 - "automate-idle-session-lifecycle/design.md"
Cohesion: 0.22
Nodes (8): 1. Serialize shell events, visibility, persistence outcomes, and activation through one session owner, 2. Process shell-start and command-start events before destructive handling, 3. Hidden completion retains the shell until its terminal is opened and later dismissed idle, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 21 - "embed-interactive-terminal/design.md"
Cohesion: 0.22
Nodes (8): 1. Pin SwiftTerm behind a terminal adapter and use a native PTY backend, 2. Launch interactive zsh using an app-scoped startup shim that preserves normal startup order and ZDOTDIR without editing user files, 3. Retain sessions conservatively on dismissal at this stage; automatic archive/disposal awaits storage and reliable job tracking, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 22 - "persist-session-transcripts/design.md"
Cohesion: 0.22
Nodes (8): 1. Use versioned SQLite metadata and full-text-search-ready text extraction with per-session append-only transcript/event chunks in Application Support, 2. Transactionally mark an archive complete after its output flush succeeds, 3. Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 23 - "preserve-drafts-and-grace-period/design.md"
Cohesion: 0.22
Nodes (8): 1. Use additive ZLE hooks/widgets to capture BUFFER and cursor, including multiline/paste, without rewriting the user configuration or replacing existing widget behavior, 2. Persist draft and cursor with the same transcript transaction, 3. Replace the temporary always-retain draft contract with the precise grace behavior, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 24 - "prove-transcript-continuation/design.md"
Cohesion: 0.22
Nodes (8): 1. Build the proof against the pinned terminal adapter and real fresh zsh backend, using fixture chunks and size events before production archive storage, 2. Reconstruct old screen/output state offline with effects disabled and persist compatible styled chunks/checkpoints, 3. Treat adapter suitability as a gate: demonstrate virtualization, prompt separation, copy, and resize before persistence integration, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 25 - "track-shell-jobs-and-ownership/design.md"
Cohesion: 0.22
Nodes (8): 1. Use additive preexec/precmd hooks over a private structured control channel separate from terminal bytes, 2. Query jobs at meaningful events, tracking foreground/background ownership rather than polling by process name, 3. Detached descendants are a feasibility gate: require a demonstrated ownership strategy covering the contract, and stop dependent automatic-disposal work if it fails, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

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

### Community 32 - "Requirement: Native popup foundation"
Cohesion: 0.20
Nodes (9): menu-bar-interface Specification, Purpose, Requirement: Configurable popup shortcut, Requirement: Native popup foundation, Requirements, Scenario: Activate immediately after launch, Scenario: Open from another application, Scenario: Toggle placeholder popup (+1 more)

### Community 33 - "Requirement: Native popup foundation"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Purpose, Requirement: Configurable popup shortcut, Requirement: Native popup foundation, Scenario: Activate immediately after launch, Scenario: Open from another application, Scenario: Toggle placeholder popup, Scenario: Use saved shortcut

### Community 34 - "embed-interactive-terminal/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 35 - "persist-session-transcripts/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 36 - "preserve-drafts-and-grace-period/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 37 - "prove-transcript-continuation/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 38 - "track-shell-jobs-and-ownership/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 39 - "ADDED Requirements"
Cohesion: 0.25
Nodes (7): ADDED Requirements, Requirement: Application quit, Requirement: Command metadata and uncertain state, Requirement: Structured shell activity, Scenario: Prompt with background job, Scenario: Quit with hidden work, Scenario: Unavailable integration

### Community 40 - "verify-and-package-menu-bar-terminal/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 41 - "original-build-menu-bar-terminal/tasks.md"
Cohesion: 0.29
Nodes (6): 1. Native foundation and terminal feasibility, 2. Shell integration and lifecycle core, 3. Durable transcripts and continuation, 4. Retention and deletion, 5. Menu bar popup and history, 6. End-to-end and resource acceptance

### Community 42 - "2026-10-16-create-menu-bar-popup/design.md"
Cohesion: 0.25
Nodes (7): 1. Use Swift and AppKit NSStatusItem/NSPopover in an accessory app, 2. Select and document the deployment target from the installed toolchain, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 43 - "ADDED Requirements"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Purpose, Requirement: Hidden output draining, Requirement: No per-archive running work, Scenario: Hundreds of archives, Scenario: Noisy hidden command

### Community 44 - "ADDED Requirements"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Purpose, Requirement: Interactive terminal input and resize, Requirement: User zsh configuration, Scenario: Interact across dismissal, Scenario: New terminal

### Community 45 - "ADDED Requirements"
Cohesion: 0.29
Nodes (6): ADDED Requirements, Purpose, Requirement: Incremental continuation surface, Requirement: Safe historical rendering, Scenario: Historical control sequence, Scenario: Large history fixture

### Community 46 - "ADDED Requirements"
Cohesion: 0.33
Nodes (5): ADDED Requirements, Requirement: Incremental durable session storage, Requirement: Interrupted work and storage failures, Scenario: Archive cannot be written, Scenario: Restart after archive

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
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Close without saving, Scenario: Discard unstarred work

### Community 56 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Status and unread completion, Scenario: Hidden command completes

### Community 57 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Menu bar popup access, Scenario: Toggle popup

### Community 58 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Bounded transcript persistence, Scenario: Large output persistence

### Community 59 - "ADDED Requirements"
Cohesion: 0.50
Nodes (3): ADDED Requirements, Requirement: Measured idle efficiency, Scenario: Lifecycle resource verification

### Community 68 - "original-build-menu-bar-terminal/proposal.md"
Cohesion: 0.29
Nodes (6): Capabilities, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 69 - "planning/README.md"
Cohesion: 0.29
Nodes (4): Build and run, Menu Bar Terminal, Planned increments, Verification

### Community 70 - "Menu bar terminal implementation roadmap"
Cohesion: 0.33
Nodes (6): Design decisions carried forward, How to use the series, Menu bar terminal implementation roadmap, Ordered changes, Original requirement coverage, Original task coverage

### Community 71 - "Popup foundation verification"
Cohesion: 0.29
Nodes (7): Automated verification, Build and compatibility, Direct UI inspection and limits, Empty-app idle baseline, Popup foundation verification, Re-verification after startup fixes, Reproduce

### Community 73 - "2026-10-16-create-menu-bar-popup/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 78 - "PopupChecks/main.swift"
Cohesion: 0.23
Nodes (8): AppKit, Carbon, OSLog, PopupUI, check(), Bool, String, TerminalCore

## Knowledge Gaps
- **328 isolated node(s):** `PackageDescription`, `.acceptsFirstResponder`, `.isValid`, `.display`, `invalid` (+323 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Shortcut` connect `Shortcut` to `AppController`, `PopupViewController`?**
  _High betweenness centrality (0.012) - this node is a cross-community bridge._
- **Why does `AppController` connect `AppController` to `Shortcut`, `PopupViewController`, `PopupChecks/main.swift`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **Why does `PopupViewController` connect `PopupViewController` to `Shortcut`, `AppController`, `PopupChecks/main.swift`?**
  _High betweenness centrality (0.006) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `AppController` (e.g. with `runChecks()` and `PopupViewController`) actually correct?**
  _`AppController` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 11 inferred relationships involving `runChecks()` (e.g. with `AppController` and `.changeShortcut()`) actually correct?**
  _`runChecks()` has 11 INFERRED edges - model-reasoned connections that need verification._
- **What connects `PackageDescription`, `.acceptsFirstResponder`, `.isValid` to the rest of the system?**
  _328 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Shortcut` be split into smaller, more focused modules?**
  _Cohesion score 0.07315233785822021 - nodes in this community are weakly interconnected._