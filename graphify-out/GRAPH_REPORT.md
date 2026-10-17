# Graph Report - menu_bar_terminal  (2026-10-17)

## Corpus Check
- 205 files · ~236,353 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 4272 nodes · 9978 edges · 228 communities (208 shown, 20 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 815 edges (avg confidence: 0.82)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c1a9fdc5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Shortcut
- add-archive-deletion-recovery/tasks.md
- Bool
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
- Decisions
- Requirement: Normal quit confirmation
- verify-and-package-menu-bar-terminal/design.md
- add-archive-deletion-recovery/proposal.md
- add-history-and-session-reopening/proposal.md
- add-history-search-and-export/proposal.md
- add-stars-and-archive-expiry/proposal.md
- automate-idle-session-lifecycle/proposal.md
- Requirements
- Requirement: Native popup foundation
- Requirement: Explicit new session replacement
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
- Requirement: Search and output access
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
- PackageDescription
- planning/README.md
- TerminalAdapter
- Menu bar terminal implementation roadmap
- README.md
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
- KittyFunctionalKey
- preserve-drafts-and-grace-period/tasks.md
- prove-transcript-continuation/tasks.md
- Int
- TerminalView
- 2026-10-16-embed-interactive-terminal/proposal.md
- Requirements
- ADDED Requirements
- Requirement: Save before New session replacement
- TerminalView
- SearchOptions
- CaretView
- MetalTerminalRenderer.swift
- Buffer
- MetalFrameCoordinator
- Int
- LocalProcess
- CaretView
- FunctionalEncoding
- Position
- TerminalView
- .handlePrint
- TerminalView
- NSEvent
- BoxDrawingRenderer.swift
- CharData
- Coordinator
- TerminalBidi
- Shaders.metal
- TerminalAccessory
- uitiLog
- CC
- BufferLine
- NSRange
- CircularList
- Terminal
- TerminalFindBarView
- Int
- KittyKeyboardEncoder
- ArraySlice
- SemanticPromptClickMode
- SemanticPromptKind
- GlyphAtlas
- .implicitLinkMatch
- NSColor
- Equatable
- LocalProcessTerminalView
- String
- WindowManipulationCommand
- GlyphEntry
- MetalRendererStatus
- Topics
- SearchEngine
- CursorStyle
- CGPoint
- .setNeedsDisplay
- Bool
- .drawTerminalContents
- .singleTap
- UnicodeUtil
- .queueMetalDisplay
- TextPosition
- CoreGraphics
- Bidirectional Text (BiDi)
- Customizing the Terminal
- Topics
- HangulInput
- .beginWindowMouseMovedFallback
- ParserAction
- AppleTerminalView.swift
- .queuePendingDisplay
- CGRect
- TerminalOptions
- BlockElementRect
- buildDrawDataPass
- Color
- SixelDcsHandler
- MetalError
- KittyKeyboardModifiers
- DoubleButton
- UIColor
- Int
- TTImage
- SnapshotRow
- HeadlessTerminal
- TerminalDebugView
- .pressesBegan
- draw
- HotKeyRegistrar
- .canPerformAction
- Int
- Line
- Requirements
- CGFloat
- ParserState
- TerminalViewDelegate
- .setupOptions
- .doCommand
- GPU-Accelerated Rendering
- Graphics Support
- .fork
- Topics
- Headless Terminal Usage
- .decode
- .getAttributes
- Decisions
- Requirement: Explicit new session replacement
- TextRange
- BellStyle
- .colorsChanged
- Getting Started with SwiftTerm
- UnderlineStyle
- .selectNone
- Connecting via SSH
- Foundation
- ProgressReportState
- .updateLinkHighlightIfNeeded
- 2026-10-17-add-new-session-action/proposal.md
- Requirement: Integrated popup action confirmations
- Topics
- .handleSemanticPromptClick
- AppKit
- SemanticContentCode
- SemanticPromptClickModifiers
- SemanticInputState
- SelectionMode
- KittyKey
- MouseProtocolEncoding
- TerminalConformance
- .init
- RenderLineMode
- LocalProcess.swift
- Data
- SemanticScanState
- .startSelectionTimer
- MetalBufferingMode
- Search
- PendingKoreanResyllabificationResult
- UnicodeWidthData
- compareResult

## God Nodes (most connected - your core abstractions)
1. `Terminal` - 578 edges
2. `TerminalView` - 269 edges
3. `TerminalView` - 248 edges
4. `Buffer` - 143 edges
5. `KittyFunctionalKey` - 130 edges
6. `TerminalView` - 103 edges
7. `.lines` - 90 edges
8. `BufferLine` - 85 edges
9. `Position` - 78 edges
10. `ArraySlice` - 59 edges

## Surprising Connections (you probably didn't know these)
- `MetalRecoverySignpost` --calls--> `OSLog`  [INFERRED]
  Vendor/SwiftTerm/Sources/SwiftTerm/Apple/Metal/MetalRendererRecovery.swift → Sources/PopupUI/AppController.swift
- `EscapeSequenceParser` --calls--> `OSLog`  [INFERRED]
  Vendor/SwiftTerm/Sources/SwiftTerm/EscapeSequenceParser.swift → Sources/PopupUI/AppController.swift
- `checkTranscript()` --calls--> `.lines`  [INFERRED]
  Sources/PopupChecks/TranscriptChecks.swift → Vendor/SwiftTerm/Sources/SwiftTerm/Buffer.swift
- `check()` --references--> `String`  [EXTRACTED]
  Sources/PopupChecks/main.swift → Vendor/SwiftTerm/Sources/SwiftTerm/iOS/iOSTextStorage.swift
- `awaitCondition()` --references--> `String`  [EXTRACTED]
  Sources/PopupChecks/main.swift → Vendor/SwiftTerm/Sources/SwiftTerm/iOS/iOSTextStorage.swift

## Import Cycles
- None detected.

## Communities (228 total, 20 thin omitted)

### Community 0 - "Shortcut"
Cohesion: 0.14
Nodes (14): Codable, UserDefaults, Shortcut, .display, .isValid, ShortcutCoordinator, ShortcutPreferences, .saved (+6 more)

### Community 2 - "Bool"
Cohesion: 0.07
Nodes (16): BidiStateProperty, autodetectDirection, boxMirroring, fallbackDirection, supportMode, KeyboardModeState, MouseMode, anyEvent (+8 more)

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
Cohesion: 0.10
Nodes (32): NSApplication, NSApplicationDelegate, NSObject, NSPopoverDelegate, NSRunningApplication, NSStatusItem, awaitCondition(), check() (+24 more)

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
Nodes (8): 1. Add equal-size terminal/history routes, Back, paginated metadata rows, and Reopen last ordered by last archival time, 2. Show bounded saved output alongside a fresh shell and replace the same archive, 3. Titles follow executed commands, never drafts; use Untitled session before execution and expose full truncated titles on hover, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

### Community 16 - "ADDED Requirements"
Cohesion: 0.20
Nodes (9): ADDED Requirements, Requirement: Fresh-shell continuation, Requirement: Last-command titles, Requirement: Manual archive action, Scenario: Continue package maintenance, Scenario: Long command, Scenario: Repeated reopening replaces the same entry, Scenario: Save current idle work (+1 more)

### Community 17 - "add-history-search-and-export/design.md"
Cohesion: 0.22
Nodes (8): 1. Use SQLite full-text search over incrementally extracted text and paginated metadata/results, 2. Add archive details as a route with the same outer popup dimensions, showing countdown only there and indefinite retention for stars, 3. Copy and export only the retained output, Context, Decisions, Goals / Non-Goals, Migration Plan, Risks / Trade-offs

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
Cohesion: 0.10
Nodes (12): NSButton, NSViewController, PopupViewController, .isConfirming, ShortcutRecorder, .acceptsFirstResponder, Any, Bool (+4 more)

### Community 22 - "persist-session-transcripts/design.md"
Cohesion: 0.18
Nodes (10): 1. Store versioned bounded colored snapshots and metadata in Application Support, 2. Transactionally mark an archive complete after its output flush succeeds, 3. Use tombstones and retryable file cleanup because database transactions cannot atomically remove transcript files, 4. Archive explicit exit before replacing the session, Context, Decisions, Goals / Non-Goals, Migration Plan (+2 more)

### Community 23 - "preserve-drafts-and-grace-period/design.md"
Cohesion: 0.20
Nodes (9): 1. Use additive ZLE hooks/widgets to capture BUFFER and cursor, including multiline/paste, without rewriting the user configuration or replacing existing widget behavior, 2. Persist draft and cursor with the same transcript transaction, 3. Replace the temporary always-retain draft contract with the precise grace behavior, 4. Cancel grace on explicit session exit, Context, Decisions, Goals / Non-Goals, Migration Plan (+1 more)

### Community 24 - "Decisions"
Cohesion: 0.18
Nodes (10): 1. Use bounded rendered snapshots rather than raw escape-sequence replay, 2. Restore one continuous terminal surface, 3. Start fresh runtime state without restarting old work, 4. Gate persistence integration on the smaller contract, Adapter compatibility patch, Context, Decisions, Goals / Non-Goals (+2 more)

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

### Community 32 - "Requirements"
Cohesion: 0.10
Nodes (20): menu-bar-interface Specification, Purpose, Requirement: Configurable popup shortcut, Requirement: Integrated popup action confirmations, Requirement: Menu bar popup access, Requirement: Native popup foundation, Requirement: New session control, Requirements (+12 more)

### Community 33 - "Requirement: Native popup foundation"
Cohesion: 0.22
Nodes (8): ADDED Requirements, Purpose, Requirement: Configurable popup shortcut, Requirement: Native popup foundation, Scenario: Activate immediately after launch, Scenario: Open from another application, Scenario: Toggle placeholder popup, Scenario: Use saved shortcut

### Community 34 - "Requirement: Explicit new session replacement"
Cohesion: 0.05
Nodes (36): Purpose, Requirement: Application quit, Requirement: Command metadata and uncertain state, Requirement: Explicit new session replacement, Requirement: Interactive terminal input and resize, Requirement: Normal quit confirmation, Requirement: Replace an explicitly exited session, Requirement: Structured shell activity (+28 more)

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
Cohesion: 0.12
Nodes (16): ADDED Requirements, Purpose, Requirement: Bounded colored saved output, Requirement: Continuous saved-output terminal, Requirement: Normal terminal screen behavior, Requirement: Output restoration does not restore runtime state, Requirement: Safe historical rendering, Scenario: Colored output is restored (+8 more)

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

### Community 51 - "Requirement: Search and output access"
Cohesion: 0.40
Nodes (4): ADDED Requirements, Requirement: Search and output access, Scenario: Discarded and replaced output, Scenario: Find a training result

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
Cohesion: 0.08
Nodes (11): Bool, Color, Double, Int, MainActor, TerminalView, UInt8, Void (+3 more)

### Community 70 - "Menu bar terminal implementation roadmap"
Cohesion: 0.33
Nodes (6): Design decisions carried forward, How to use the series, Menu bar terminal implementation roadmap, Ordered changes, Original requirement coverage, Original task coverage

### Community 71 - "README.md"
Cohesion: 0.04
Nodes (37): Menu Bar Terminal — Kanban, Status guide, Behavior and implementation, Evidence, Inline confirmation follow-up, New session verification, Pre-storage boundary, Automated verification (+29 more)

### Community 73 - "2026-10-16-create-menu-bar-popup/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 78 - "TerminalSession"
Cohesion: 0.06
Nodes (37): Darwin, DispatchSourceRead, DispatchSourceWrite, Duration, PTYSupport, CommandRecord, ShellActivity, idle (+29 more)

### Community 81 - "PTYSupport.c"
Cohesion: 0.44
Nodes (8): pid_t, terminal_hangup_paused_job(), terminal_process_alive(), terminal_process_identity(), terminal_process_stopped(), terminal_same_session(), terminal_shutdown(), terminal_spawn()

### Community 85 - "KittyFunctionalKey"
Cohesion: 0.02
Nodes (112): KittyFunctionalKey, backspace, capsLock, delete, down, end, enter, escape (+104 more)

### Community 89 - "Int"
Cohesion: 0.07
Nodes (27): Compression, Glibc, Musl, KittyGraphicsControl, KittyGraphicsImage, KittyGraphicsPayload, png, rgba (+19 more)

### Community 90 - "TerminalView"
Cohesion: 0.05
Nodes (29): NSTextInputClient, NSUserInterfaceValidations, CaretView, CellDimension, CGContext, ClosedRange, Int, NotificationCenter (+21 more)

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

### Community 95 - "TerminalView"
Cohesion: 0.03
Nodes (51): CADisplayLink, UIAccessibilityReadingContent, UIKeyboardAppearance, UIKeyboardType, UIKeyInput, UIPointerInteractionDelegate, UIReturnKeyType, UIScrollView (+43 more)

### Community 96 - "SearchOptions"
Cohesion: 0.17
Nodes (10): SearchPosition, SearchResult, SearchSelection, SearchOptions, Bool, Constants, SearchService, Int (+2 more)

### Community 97 - "CaretView"
Cohesion: 0.13
Nodes (15): UIView, UIWindow, CaretView, .caretColor, .caretTextColor, .style, .tracksFocus, Bool (+7 more)

### Community 98 - "MetalTerminalRenderer.swift"
Cohesion: 0.26
Nodes (19): Float, SIMD4, buildCursorDrawData(), ClipRect, ColorCell, colorToSIMD(), ColorVertex, DrawData (+11 more)

### Community 99 - "Buffer"
Cohesion: 0.05
Nodes (30): Buffer, .activeSemanticPromptOrigin, .cols, .hasAnyImages, .hasSemanticPromptGroup, .isCursorInViewPort, .isReflowEnabled, .lines (+22 more)

### Community 100 - "MetalFrameCoordinator"
Cohesion: 0.07
Nodes (43): AnyObject, Metal, MTLCommandBufferStatus, Action, fallBackToCoreGraphics, replaceMetal, ActiveFrame, CommandBufferProbe (+35 more)

### Community 101 - "Int"
Cohesion: 0.08
Nodes (4): collect, line, cstring, Int

### Community 102 - "LocalProcess"
Cohesion: 0.13
Nodes (15): DispatchData, DispatchIO, LocalProcess, LocalProcessDelegate, Bool, DispatchQueue, DispatchSourceProcess, Error (+7 more)

### Community 103 - "CaretView"
Cohesion: 0.06
Nodes (29): CALayer, CALayerDelegate, CFTimeInterval, ProgressBarBaseView, ProgressBarColor, Bool, CGFloat, CGRect (+21 more)

### Community 104 - "FunctionalEncoding"
Cohesion: 0.50
Nodes (4): FunctionalEncoding, csiLetter, csiTilde, csiU

### Community 105 - "Position"
Cohesion: 0.14
Nodes (13): Position, .debugDescription, Int, SelectionService, .active, .debugDescription, .end, .isMultiLine (+5 more)

### Community 106 - "TerminalView"
Cohesion: 0.09
Nodes (19): ComparisonResult, UITextInput, UITextLayoutDirection, UITextStorageDirection, Any, Bool, CGPoint, CGRect (+11 more)

### Community 107 - ".handlePrint"
Cohesion: 0.11
Nodes (6): LinkRowEdgeInfo, ReadingBuffer, Character, Int32, Int8, UnicodeScalar

### Community 108 - "TerminalView"
Cohesion: 0.09
Nodes (13): Bool, Double, UInt64, TerminalView, .canScroll, .caretFrame, .effectiveCaretColor, .effectiveCaretTextColor (+5 more)

### Community 109 - "NSEvent"
Cohesion: 0.11
Nodes (5): PendingKittyKeyEvent, CGPoint, DispatchWorkItem, NSEvent, UnicodeScalar

### Community 110 - "BoxDrawingRenderer.swift"
Cohesion: 0.14
Nodes (38): addClamped(), arc(), BoxDrawingCanvas, BoxDrawingRenderer, BoxDrawingRenderItem, Corner, bl, br (+30 more)

### Community 111 - "CharData"
Cohesion: 0.08
Nodes (16): Attribute, CharData, .debugDescription, .hasPayload, .isSimpleRune, Any, Bool, Character (+8 more)

### Community 112 - "Coordinator"
Cohesion: 0.09
Nodes (21): Context, PreviewProvider, SwiftUI, UIViewRepresentable, Coordinator, PreviewTerminal, .body, PreviewTerminal_Previews (+13 more)

### Community 113 - "TerminalBidi"
Cohesion: 0.07
Nodes (52): CTTypesetter, Hashable, Hasher, Sendable, unichar, ClosedRange, UInt32, UInt32 (+44 more)

### Community 114 - "Shaders.metal"
Cohesion: 0.10
Nodes (38): constant, device, float2, float4, fragment, sampler, texture2d, ColorCell (+30 more)

### Community 115 - "TerminalAccessory"
Cohesion: 0.05
Nodes (31): UIButton, UIInputView, UIInputViewAudioFeedback, EscapeSequences, BackgroundSelectedButton, .isSelected, AnyObject, Bool (+23 more)

### Community 116 - "uitiLog"
Cohesion: 0.19
Nodes (4): UIDictationPhrase, Bool, Substring, uitiLog()

### Community 117 - "CC"
Cohesion: 0.06
Nodes (36): CC, .APC, .BPH, .CCH, .CSI, .DCS, .EPA, .ESA (+28 more)

### Community 118 - "BufferLine"
Cohesion: 0.11
Nodes (15): UnsafeMutableBufferPointer, BufferLine, .bidiState, .count, .debugDescription, .images, .isWrapped, .renderMode (+7 more)

### Community 119 - "NSRange"
Cohesion: 0.15
Nodes (6): NSRangePointer, NSRange, .empty, .isEmpty, Bool, NSAttributedString

### Community 120 - "CircularList"
Cohesion: 0.12
Nodes (9): .maxLength, CircularList, .count, .isFull, .maxLength, Bool, Int, T (+1 more)

### Community 121 - "Terminal"
Cohesion: 0.04
Nodes (20): .renderedSnapshotCursorRow, .renderedSnapshotRowCount, TimeInterval, Terminal, .activeSemanticPromptOrigin, .ansi256PaletteStrategy, .backgroundColor, .bidiAutodetectDirection (+12 more)

### Community 122 - "TerminalFindBarView"
Cohesion: 0.10
Nodes (14): NSControl, NSSearchFieldDelegate, NSVisualEffectView, Bool, Notification, NSButton, NSCoder, NSRect (+6 more)

### Community 123 - "Int"
Cohesion: 0.13
Nodes (13): Int, Range, ViewLineInfo, ViewLineSegment, .columnSpan, ViewLineSegmentBuilder, .isEmpty, BlockElementRenderItem (+5 more)

### Community 124 - "KittyKeyboardEncoder"
Cohesion: 0.24
Nodes (7): KittyKeyboardEncoder, KittyKeyEvent, Bool, Character, Int, UInt8, UnicodeScalar

### Community 125 - "ArraySlice"
Cohesion: 0.05
Nodes (25): ApcHandlerFallback, CsiHandlerFallback, DscHandlerFallback, EscHandlerFallback, ExecuteHandler, OscHandler, OscHandlerFallback, PrintHandler (+17 more)

### Community 126 - "SemanticPromptClickMode"
Cohesion: 0.22
Nodes (9): SemanticPromptClickMode, clickEventsAbsolute, clickEventsRelative, cursorKeys, none, SemanticPromptCursorClickMode, conservativeVertical, multiple (+1 more)

### Community 127 - "SemanticPromptKind"
Cohesion: 0.10
Nodes (21): CustomStringConvertible, UInt64, SemanticContent, .description, input, none, output, prompt (+13 more)

### Community 128 - "GlyphAtlas"
Cohesion: 0.13
Nodes (21): MTLPixelFormat, CGGlyph, CTFont, AtlasRegion, GlyphAtlas, GlyphAtlasFormat, bgra, .bytesPerPixel (+13 more)

### Community 129 - ".implicitLinkMatch"
Cohesion: 0.15
Nodes (10): LinkLookupLocation, buffer, screen, LinkLookupMode, explicitAndImplicit, explicitOnly, LinkMatch, RowRange (+2 more)

### Community 130 - "NSColor"
Cohesion: 0.08
Nodes (18): RGB, .native, UInt16, Color, ansi256, defaultColor, defaultInvertedColor, snapshotRGB (+10 more)

### Community 131 - "Equatable"
Cohesion: 0.09
Nodes (21): Equatable, Self, checkTranscript(), measureTranscript(), residentBytes(), Int, UInt64, OfflineSnapshotParser (+13 more)

### Community 132 - "LocalProcessTerminalView"
Cohesion: 0.13
Nodes (9): TerminalView, LocalProcessTerminalView, LocalProcessTerminalViewDelegate, Data, Double, Int, Int32, UInt8 (+1 more)

### Community 133 - "String"
Cohesion: 0.12
Nodes (13): CharSets, UInt8, Bool, Int, String, .textInputUTF16Count, Int, Range (+5 more)

### Community 134 - "WindowManipulationCommand"
Cohesion: 0.07
Nodes (28): WindowManipulationCommand, bringToFront, deiconifyWindow, iconifyWindow, maximizeWindow, maximizeWindowHorizontally, maximizeWindowVertically, moveWindowTo (+20 more)

### Community 135 - "GlyphEntry"
Cohesion: 0.15
Nodes (21): CFIndex, buildShapedSegments(), GlyphAtlasKind, color, grayscale, GlyphEntry, GlyphKey, handleAtlasChange() (+13 more)

### Community 136 - "MetalRendererStatus"
Cohesion: 0.13
Nodes (13): MetalRendererStatus, State, disabled, fellBackToCoreGraphics, healthy, recovering, waitingForFirstFrame, Date (+5 more)

### Community 137 - "Topics"
Cohesion: 0.08
Nodes (25): Bidirectional Text, Buffer Access, CharData Factories, Colors, Configuration, Creating a Terminal, Cursor, Display Updates (+17 more)

### Community 138 - "SearchEngine"
Cohesion: 0.14
Nodes (12): LineCacheEntry, NSRegularExpression, SearchEngine, Bool, Character, Int, Set, Constants (+4 more)

### Community 139 - "CursorStyle"
Cohesion: 0.17
Nodes (9): CursorStyle, blinkBar, blinkBlock, blinkUnderline, .displayName, steadyBar, steadyBlock, steadyUnderline (+1 more)

### Community 140 - "CGPoint"
Cohesion: 0.18
Nodes (3): UIAccessibilityScrollDirection, CGPoint, .contentOffset

### Community 141 - ".setNeedsDisplay"
Cohesion: 0.12
Nodes (12): NSTextView, MetalRecoverySignpost, OSSignpostID, DictationOverlayTextView, .overlayBackgroundColor, Date, Error, MetalTerminalRenderer (+4 more)

### Community 142 - "Bool"
Cohesion: 0.10
Nodes (4): NSValidatedUserInterfaceItem, MouseMovedFallbackWindowState, Any, Bool

### Community 143 - ".drawTerminalContents"
Cohesion: 0.17
Nodes (13): TTRect, cachedCGColor(), GlyphSlotFit, .isIdentity, CGColor, CGContext, CGFloat, CGGlyph (+5 more)

### Community 144 - ".singleTap"
Cohesion: 0.20
Nodes (4): UIGestureRecognizer, UILongPressGestureRecognizer, UIPanGestureRecognizer, UITapGestureRecognizer

### Community 145 - "UnicodeUtil"
Cohesion: 0.09
Nodes (26): CGPath, Bool, CGContext, Direction, left, right, Glyph, PowerlineRenderer (+18 more)

### Community 146 - ".queueMetalDisplay"
Cohesion: 0.10
Nodes (6): NSSize, .caretViewTracksFocus, .isHidden, .caretViewTracksFocus, .hasFocus, .metalScaleFactorOverride

### Community 147 - "TextPosition"
Cohesion: 0.33
Nodes (5): UITextPosition, .beginningOfDocument, .endOfDocument, TextPosition, .description

### Community 148 - "CoreGraphics"
Cohesion: 0.17
Nodes (10): Carbon.HIToolbox, CoreGraphics, CoreText, MetalKit, os, os.log, CaretView, CoreTextGlyphRasterizer (+2 more)

### Community 149 - "Bidirectional Text (BiDi)"
Cohesion: 0.09
Nodes (21): API for embedders, Arrow-key swapping, BDSM — BiDi support mode (ANSI mode 8), Bidirectional Text (BiDi), Configuration, Configuring initial state, Controlling the view, DEC private modes (DECSET/DECRST) (+13 more)

### Community 150 - "Customizing the Terminal"
Cohesion: 0.09
Nodes (21): ANSI Palette, Backspace Behavior, Change Notifications, Colors, Cursor Style, Customizing the Terminal, Fonts, Foreground and Background (+13 more)

### Community 151 - "Topics"
Cohesion: 0.09
Nodes (21): Bidirectional Text, Buffer and Content Access, Data Types, Essentials, Features, GPU Rendering, Graphics, Guides (+13 more)

### Community 152 - "HangulInput"
Cohesion: 0.20
Nodes (12): HangulInput, InsertionResult, noMatch, prefixReinserted, replacement, ResyllabificationEdit, ResyllabificationTransaction, State (+4 more)

### Community 153 - ".beginWindowMouseMovedFallback"
Cohesion: 0.21
Nodes (3): NSTrackingArea, NSWindow, ObjectIdentifier

### Community 154 - "ParserAction"
Cohesion: 0.13
Nodes (15): ParserAction, clear, csiDispatch, dcsHook, dcsPut, dcsUnhook, error, escDispatch (+7 more)

### Community 155 - "AppleTerminalView.swift"
Cohesion: 0.12
Nodes (19): CTRun, ImageIO, NSDictionary, TTFont, clearCGColorCache(), FallbackFontKey, LinkHighlightMode, always (+11 more)

### Community 156 - ".queuePendingDisplay"
Cohesion: 0.21
Nodes (12): .antiAliasCustomBlockGlyphs, .bidiHostPolicy, .customBlockGlyphs, .linkHighlightMode, .selectedTextBackgroundColor, .selectedTextForegroundColor, .antiAliasCustomBlockGlyphs, .bidiHostPolicy (+4 more)

### Community 157 - "CGRect"
Cohesion: 0.09
Nodes (12): UIFont, CGSize, UIImage, FontSet, .defaultFont, CellDimension, CGContext, CGFloat (+4 more)

### Community 158 - "TerminalOptions"
Cohesion: 0.22
Nodes (10): Ansi256PaletteStrategy, base16Lab, base16LabHarmonious, xterm, RegionalIndicatorWidth, narrow, wide, Bool (+2 more)

### Community 159 - "BlockElementRect"
Cohesion: 0.18
Nodes (12): CGFloat, BlockAlpha, dark, full, light, medium, BlockElementMapping, BlockElementRect (+4 more)

### Community 160 - "buildDrawDataPass"
Cohesion: 0.15
Nodes (22): alignToPixel(), buildDrawData(), buildDrawDataPass(), CacheSignature, CustomGlyphBitmap, CustomGlyphEntry, CustomGlyphKey, intersect() (+14 more)

### Community 161 - "Color"
Cohesion: 0.19
Nodes (6): Color, LabColor, Bool, Double, UInt16, UInt8

### Community 162 - "SixelDcsHandler"
Cohesion: 0.24
Nodes (6): SixelDcsHandler, Character, cstring, Int, UInt32, UInt8

### Community 163 - "MetalError"
Cohesion: 0.10
Nodes (18): Error, RestoreError, shellAlreadyStarted, MetalError, atlasUnavailable, commandQueueUnavailable, .description, deviceUnavailable (+10 more)

### Community 164 - "KittyKeyboardModifiers"
Cohesion: 0.24
Nodes (8): OptionSet, KittyKeyboardEventType, press, release, repeatPress, KittyKeyboardFlags, KittyKeyboardModifiers, Int

### Community 165 - "DoubleButton"
Cohesion: 0.16
Nodes (12): UIControl, UILabel, DoubleButton, .primaryText, .secondaryText, Bool, CGFloat, CGRect (+4 more)

### Community 166 - "UIColor"
Cohesion: 0.17
Nodes (8): Color, .nsColor, .uiColor, CGFloat, Color, TTColor, UIColor, .nativeForegroundColor

### Community 167 - "Int"
Cohesion: 0.22
Nodes (5): NSAttributedString.Key, NSMutableAttributedString, NSAttributedString, Int, NSAttributedString

### Community 168 - "TTImage"
Cohesion: 0.19
Nodes (9): CGImage, AppleImage, CGSize, Data, UInt32, UInt8, ImageCell, Int (+1 more)

### Community 169 - "SnapshotRow"
Cohesion: 0.48
Nodes (5): SnapshotRow, SnapshotRun, Bool, Color, Int

### Community 170 - "HeadlessTerminal"
Cohesion: 0.18
Nodes (6): HeadlessTerminal, DispatchQueue, Int, Int32, UInt8, winsize

### Community 171 - "TerminalDebugView"
Cohesion: 0.19
Nodes (10): Bool, CGFloat, CGRect, Int, NSAttributedString, NSCoder, NSRect, NSTextField (+2 more)

### Community 172 - ".pressesBegan"
Cohesion: 0.21
Nodes (8): UIKey, UIKeyboardHIDUsage, UIPress, UIPressesEvent, PendingKittyKeyEvent, Set, Timer, UnicodeScalar

### Community 173 - "draw"
Cohesion: 0.20
Nodes (17): KeyPath, MTLRenderCommandEncoder, MTLRenderPipelineState, SIMD2, draw(), drawCellBuffer(), drawFrameData(), drawImageBatches() (+9 more)

### Community 174 - "HotKeyRegistrar"
Cohesion: 0.16
Nodes (11): EventHandlerRef, EventHotKeyRef, LocalizedError, OSType, HotKeyRegistrar, Void, ShortcutError, .errorDescription (+3 more)

### Community 175 - ".canPerformAction"
Cohesion: 0.23
Nodes (3): Any, ClosedRange, Selector

### Community 176 - "Int"
Cohesion: 0.22
Nodes (12): MTLBuffer, BufferPool, ImageDrawBuffer, makeImageDrawBuffers(), makeRowBuffers(), makeStaticBuffer(), RowCacheEntry, RowDrawBuffers (+4 more)

### Community 177 - "Line"
Cohesion: 0.21
Nodes (7): CustomDebugStringConvertible, Line, .debugDescription, .startLine, .startLocation, LineFragment, Int

### Community 178 - "Requirements"
Cohesion: 0.11
Nodes (17): Purpose, Requirement: Bounded colored saved output, Requirement: Continuous saved-output terminal, Requirement: Normal terminal screen behavior, Requirement: Output restoration does not restore runtime state, Requirement: Safe historical rendering, Requirements, Scenario: Colored output is restored (+9 more)

### Community 179 - "CGFloat"
Cohesion: 0.10
Nodes (10): NSImage, NSScroller, FontSet, .defaultFont, CGFloat, CGRect, CGSize, NSCoder (+2 more)

### Community 180 - "ParserState"
Cohesion: 0.12
Nodes (16): ParserState, apcString, csiEntry, csiIgnore, csiIntermediate, csiParam, dcsEntry, dcsIgnore (+8 more)

### Community 181 - "TerminalViewDelegate"
Cohesion: 0.21
Nodes (4): FileManager, TerminalViewDelegate, Data, URL

### Community 182 - ".setupOptions"
Cohesion: 0.15
Nodes (4): CellDimension, .lineSpacing, .font, .font

### Community 184 - "GPU-Accelerated Rendering"
Cohesion: 0.15
Nodes (12): Architecture Notes, Buffering Mode, Configuration, Enabling GPU Rendering, Enabling Metal Rendering, Environment Variables, Error Handling, Error Handling (+4 more)

### Community 185 - "Graphics Support"
Cohesion: 0.15
Nodes (12): Cache Limits, Configuration, Graphics Support, Implementing Graphics in a Custom Front-End, iTerm2 Inline Images, Kitty Graphics Protocol, Overview, Sixel (+4 more)

### Community 186 - ".fork"
Cohesion: 0.22
Nodes (8): CChar, UnsafeMutablePointer, CStringArray, PseudoTerminalHelpers, Int, Int32, pid_t, winsize

### Community 187 - "Topics"
Cohesion: 0.17
Nodes (11): Appearance, Behavior, Colors, Getting Default Options, Graphics, Overview, Scrollback, Terminal Dimensions (+3 more)

### Community 188 - "Headless Terminal Usage"
Cohesion: 0.17
Nodes (11): Basic Usage, Custom Terminal Size, Dispatch Queue, Headless Terminal Usage, Overview, Playback, Reading Terminal Output, Recording (+3 more)

### Community 189 - ".decode"
Cohesion: 0.30
Nodes (8): KittyPlaceholder, KittyPlaceholderCell, KittyPlaceholderDecoder, KittyPlaceholderRenderPlacement, CGSize, Character, Int, UInt32

### Community 190 - ".getAttributes"
Cohesion: 0.25
Nodes (7): NSUnderlineStyle, cachedCTLine(), Any, CTLine, NSAttributedString, TTColor, .effectiveNativeForegroundColor

### Community 191 - "Decisions"
Cohesion: 0.18
Nodes (10): Confirm potentially destructive replacement, Context, Decisions, Goals / Non-Goals, Integrate popup confirmations into the popup UI, Migration Plan, Reuse terminal shutdown semantics, Risks / Trade-offs (+2 more)

### Community 192 - "Requirement: Explicit new session replacement"
Cohesion: 0.18
Nodes (10): ADDED Requirements, Requirement: Explicit new session replacement, Scenario: Cancel replacement, Scenario: Cancel replacement with an unsubmitted draft, Scenario: Confirm replacement of running work, Scenario: Confirm replacement with an unsubmitted draft, Scenario: Hide active work, Scenario: Replace idle session (+2 more)

### Community 193 - "TextRange"
Cohesion: 0.12
Nodes (17): UITextRange, UITextSelectionRect, Bool, CGRect, NSWritingDirection, TextRange, .description, .end (+9 more)

### Community 194 - "BellStyle"
Cohesion: 0.20
Nodes (8): CaseIterable, BellStyle, .displayName, none, sound, soundAndVisual, .tagName, visual

### Community 195 - ".colorsChanged"
Cohesion: 0.24
Nodes (4): Color, .backgroundOpacity, .nativeBackgroundColor, .backgroundOpacity

### Community 196 - "Getting Started with SwiftTerm"
Cohesion: 0.20
Nodes (9): Adding SwiftTerm to Your Project, Getting Started with SwiftTerm, Headless: Scripting and Testing, iOS: Embedding a Terminal, macOS: Custom Data Source, macOS: Embedding a Local Terminal, Next Steps, Overview (+1 more)

### Community 197 - "UnderlineStyle"
Cohesion: 0.20
Nodes (9): CharacterStyle, UInt8, UnderlineStyle, curly, dashed, dotted, double, none (+1 more)

### Community 198 - ".selectNone"
Cohesion: 0.25
Nodes (3): Bool, Int, TerminalView

### Community 199 - "Connecting via SSH"
Cohesion: 0.22
Nodes (8): Connecting via SSH, Environment Variables, Example with swift-nio-ssh, macOS vs iOS, Other SSH Libraries, Overview, Terminal Size Reporting, The Wiring Pattern

### Community 200 - "Foundation"
Cohesion: 0.08
Nodes (7): Foundation, UIKit, Array, NSAttributedString, Bool, AccessibilityService, SyncDebug

### Community 201 - "ProgressReportState"
Cohesion: 0.11
Nodes (14): .displayText, BufferKind, active, alt, normal, ProgressReportState, error, indeterminate (+6 more)

### Community 202 - ".updateLinkHighlightIfNeeded"
Cohesion: 0.29
Nodes (5): UIHoverGestureRecognizer, UIKeyModifierFlags, UIPointerInteraction, UIPointerRegion, UIPointerRegionRequest

### Community 203 - "2026-10-17-add-new-session-action/proposal.md"
Cohesion: 0.25
Nodes (7): Capabilities, Dependencies and completion, Impact, Modified Capabilities, New Capabilities, What Changes, Why

### Community 204 - "Requirement: Integrated popup action confirmations"
Cohesion: 0.25
Nodes (7): ADDED Requirements, Requirement: Integrated popup action confirmations, Requirement: New session control, Scenario: Cancel inline New session, Scenario: Confirm popup Quit, Scenario: Quit using Command–Q, Scenario: Start fresh from the popup

### Community 205 - "Topics"
Cohesion: 0.25
Nodes (7): Creating a Headless Terminal, ``HeadlessTerminal``, Overview, Runtime Configuration, Sending Data, Terminal and Process Access, Topics

### Community 207 - "AppKit"
Cohesion: 0.11
Nodes (11): AppKit, Carbon, OSLog, PopupUI, QuartzCore, SwiftTerm, TerminalCore, NSAttributedString (+3 more)

### Community 208 - "SemanticContentCode"
Cohesion: 0.20
Nodes (10): .semanticContent, SemanticContentCode, .content, input, none, output, promptContinuation, promptInitial (+2 more)

### Community 209 - "SemanticPromptClickModifiers"
Cohesion: 0.33
Nodes (6): SemanticPromptClickBehavior, disabled, enabled, requireModifier, SemanticPromptClickModifiers, UInt8

### Community 210 - "SemanticInputState"
Cohesion: 0.40
Nodes (5): SemanticInputState, armed, idle, prompt, submitted

### Community 211 - "SelectionMode"
Cohesion: 0.67
Nodes (3): SelectionMode, character, word

### Community 212 - "KittyKey"
Cohesion: 0.33
Nodes (5): KittyKey, functional, none, unicode, UInt32

### Community 213 - "MouseProtocolEncoding"
Cohesion: 0.33
Nodes (6): MouseProtocolEncoding, sgr, sgrPixel, urxvt, utf8, x10

### Community 214 - "TerminalConformance"
Cohesion: 0.33
Nodes (6): TerminalConformance, vt100, vt200, vt300, vt400, vt500

### Community 216 - ".init"
Cohesion: 0.40
Nodes (3): CGRect, NSCoder, NSFont

### Community 217 - "RenderLineMode"
Cohesion: 0.40
Nodes (5): RenderLineMode, doubledDown, doubledTop, doubleWidth, single

### Community 218 - "LocalProcess.swift"
Cohesion: 0.50
Nodes (3): Dispatch, Subprocess, System

### Community 221 - "SemanticScanState"
Cohesion: 0.40
Nodes (5): SemanticScanState, csi, escape, ground, ss3

### Community 222 - ".startSelectionTimer"
Cohesion: 0.50
Nodes (3): escaping, MainActor, Task

### Community 223 - "MetalBufferingMode"
Cohesion: 0.50
Nodes (3): MetalBufferingMode, perFrameAggregated, perRowPersistent

### Community 224 - "Search"
Cohesion: 0.50
Nodes (3): Built-in macOS Find Bar, Custom Search UI, Search

### Community 225 - "PendingKoreanResyllabificationResult"
Cohesion: 0.50
Nodes (4): PendingKoreanResyllabificationResult, completed, none, prefixReinserted

### Community 231 - "compareResult"
Cohesion: 0.50
Nodes (4): compareResult, after, before, equal

## Knowledge Gaps
- **1154 isolated node(s):** `.acceptsFirstResponder`, `.isConfirming`, `.text`, `.text`, `.utf8Bytes` (+1149 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Terminal` connect `Terminal` to `.implicitLinkMatch`, `NSColor`, `Equatable`, `Bool`, `String`, `WindowManipulationCommand`, `SearchEngine`, `CursorStyle`, `CGPoint`, `Bool`, `.singleTap`, `.queueMetalDisplay`, `.beginWindowMouseMovedFallback`, `.queuePendingDisplay`, `TerminalOptions`, `SixelDcsHandler`, `KittyKeyboardModifiers`, `Int`, `TTImage`, `SnapshotRow`, `HeadlessTerminal`, `TerminalDebugView`, `.canPerformAction`, `Line`, `CGFloat`, `TerminalViewDelegate`, `.setupOptions`, `.colorsChanged`, `TerminalAdapter`, `.selectNone`, `ProgressReportState`, `.handleSemanticPromptClick`, `SemanticPromptClickModifiers`, `MouseProtocolEncoding`, `TerminalConformance`, `Int`, `TerminalView`, `Data`, `SemanticScanState`, `TerminalView`, `SearchOptions`, `Buffer`, `Int`, `LocalProcess`, `CaretView`, `Position`, `.handlePrint`, `TerminalView`, `NSEvent`, `CharData`, `TerminalBidi`, `TerminalAccessory`, `uitiLog`, `CC`, `BufferLine`, `ArraySlice`, `SemanticPromptClickMode`?**
  _High betweenness centrality (0.239) - this node is a cross-community bridge._
- **Why does `String` connect `String` to `Shortcut`, `GlyphAtlas`, `NSColor`, `Equatable`, `LocalProcessTerminalView`, `.implicitLinkMatch`, `GlyphEntry`, `AppController`, `SearchEngine`, `CursorStyle`, `Bool`, `UnicodeUtil`, `TextPosition`, `PopupViewController`, `HangulInput`, `TerminalOptions`, `buildDrawDataPass`, `Color`, `MetalError`, `KittyKeyboardModifiers`, `DoubleButton`, `Int`, `SnapshotRow`, `HeadlessTerminal`, `TerminalDebugView`, `.pressesBegan`, `HotKeyRegistrar`, `Line`, `CGFloat`, `TerminalViewDelegate`, `.doCommand`, `.fork`, `TextRange`, `BellStyle`, `TerminalAdapter`, `UnderlineStyle`, `.selectNone`, `Foundation`, `ProgressReportState`, `TerminalSession`, `Int`, `TerminalView`, `TerminalView`, `SearchOptions`, `Buffer`, `MetalFrameCoordinator`, `Int`, `LocalProcess`, `Position`, `TerminalView`, `.handlePrint`, `TerminalView`, `NSEvent`, `CharData`, `Coordinator`, `TerminalAccessory`, `uitiLog`, `BufferLine`, `NSRange`, `Terminal`, `TerminalFindBarView`, `Int`, `KittyKeyboardEncoder`, `ArraySlice`, `SemanticPromptKind`?**
  _High betweenness centrality (0.193) - this node is a cross-community bridge._
- **Why does `TerminalView` connect `TerminalView` to `NSColor`, `String`, `MetalRendererStatus`, `.setNeedsDisplay`, `Bool`, `.queueMetalDisplay`, `CoreGraphics`, `PopupViewController`, `.beginWindowMouseMovedFallback`, `AppleTerminalView.swift`, `.queuePendingDisplay`, `TerminalOptions`, `KittyKeyboardModifiers`, `TerminalDebugView`, `CGFloat`, `TerminalViewDelegate`, `.setupOptions`, `.doCommand`, `BellStyle`, `.colorsChanged`, `.selectNone`, `Foundation`, `MetalBufferingMode`, `SearchOptions`, `MetalFrameCoordinator`, `CaretView`, `Position`, `TerminalView`, `NSEvent`, `CharData`, `TerminalBidi`, `NSRange`, `Terminal`, `TerminalFindBarView`, `ArraySlice`, `SemanticPromptKind`?**
  _High betweenness centrality (0.107) - this node is a cross-community bridge._
- **Are the 27 inferred relationships involving `Terminal` (e.g. with `.dispatchExecute()` and `.dispatchOsc()`) actually correct?**
  _`Terminal` has 27 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalView` (e.g. with `MetalAutomaticRecoveryPolicy` and `TextPosition`) actually correct?**
  _`TerminalView` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 2 inferred relationships involving `TerminalView` (e.g. with `MetalAutomaticRecoveryPolicy` and `SemanticPromptPointerSnapshot`) actually correct?**
  _`TerminalView` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Are the 10 inferred relationships involving `Buffer` (e.g. with `.makeBuffer()` and `makeStaticBuffer()`) actually correct?**
  _`Buffer` has 10 INFERRED edges - model-reasoned connections that need verification._