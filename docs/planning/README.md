# Menu bar terminal implementation roadmap

The former `build-menu-bar-terminal` change has been superseded by the ordered changes below. The first eleven increments, through archive deletion recovery, are implemented, verified, and archived; history search and export are implemented and verified but await archival; final packaging remains planned. Its original proposal, design, specs, metadata, and tasks are preserved unchanged in [the reference folder](original-build-menu-bar-terminal/proposal.md). This reference is not an active OpenSpec change and has not been archived or merged into main specs.

## How to use the series

`create-menu-bar-popup` and `embed-interactive-terminal` are complete and archived. `track-shell-jobs-and-ownership` and `add-new-session-action` are complete and archived. `prove-transcript-continuation` is complete and archived. `persist-session-transcripts` is complete and archived. History and session reopening, automatic idle lifecycle, and draft preservation are also complete and archived. Stars and archive retention are complete and archived. Archive deletion recovery and bulk actions are complete and archived. `add-history-search-and-export` (search, archive details, and output access) is implemented and verified; archive it before beginning `verify-and-package-menu-bar-terminal`. Verify and archive each prerequisite before starting its successor. All planning artifacts exist, but artifact readiness is not dependency readiness: OpenSpec does not enforce these cross-change dependencies. Each successor assumes the previous increments have landed; reconcile its delta with the resulting main specs and actual implementation before applying. Later changes may be revised after the adapter/process feasibility results.

Early increments intentionally expose less behavior: the first popup is a placeholder, the first terminal retains its shell when hidden, draft switching remains blocked until draft capture, and recovery appears only after retention. These are intermediate development milestones, not the full product contract. Resource and correctness checks belong in each increment; the final change verifies combined behavior.

## Ordered changes

| Order | Change | Completion demonstration | Depends on | Tasks |
| --- | --- | --- | --- | --- |
| 01 | [create-menu-bar-popup](../../openspec/changes/archive/2026-10-16-create-menu-bar-popup/proposal.md) | A locally built accessory app opens an anchored placeholder popup from its icon or configurable shortcut, accepts focus, and dismisses on outside click. | None | 5 |
| 02 | [embed-interactive-terminal](../../openspec/changes/archive/2026-10-16-embed-interactive-terminal/proposal.md) | The popup runs interactive zsh, survives hiding, drains noisy output, and shuts down its directly owned session on quit. | create-menu-bar-popup | 6 |
| 03 | [track-shell-jobs-and-ownership](../../openspec/changes/archive/2026-10-16-track-shell-jobs-and-ownership/proposal.md) | Commands, exit results, directories, and uncertain job state are observable, and quit cleans up attached jobs while respecting explicit detachment and leaving unrelated terminals untouched. | embed-interactive-terminal | 5 |
| 04 | [add-new-session-action](../../openspec/changes/archive/2026-10-17-add-new-session-action/proposal.md) | New session replaces idle shells, confirms before stopping active work, and starts fresh without restarting the app. | track-shell-jobs-and-ownership | 5 |
| 05 | [prove-transcript-continuation](../../openspec/changes/archive/2026-10-17-prove-transcript-continuation/proposal.md) | A fixture harness shows the newest 2,000 colored rows alongside a fresh prompt with safe rendering and no truncation notice. | add-new-session-action | 5 |
| 06 | [persist-session-transcripts](../../openspec/changes/archive/2026-10-19-persist-session-transcripts/proposal.md) | The newest 2,000 colored rows and session metadata survive restart; failed archival retains retryable work. | prove-transcript-continuation | 7 |
| 07 | [add-history-and-session-reopening](../../openspec/changes/archive/2026-10-19-add-history-and-session-reopening/proposal.md) | History and Reopen last show retained output beside a fresh shell in its saved directory (home fallback); rearchival replaces the same entry and refreshes metadata/expiry. | persist-session-transcripts | 5 |
| 08 | [automate-idle-session-lifecycle](../../openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/proposal.md) | Safely idle work archives on dismissal, active work survives, Keep idle retains sessions, and hidden completion stays unread until its terminal is opened. | add-history-and-session-reopening | 5 |
| 09 | [preserve-drafts-and-grace-period](../../openspec/changes/archive/2026-10-20-preserve-drafts-and-grace-period/proposal.md) | Hidden drafts retain the shell for five minutes, then archive text/cursor; reopening restores editable input without executing it. | automate-idle-session-lifecycle | 6 |
| 10 | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) | Unstarred archives expire after seven days, stars persist and protect deletion, and unstar resets a full week. | preserve-drafts-and-grace-period | 6 |
| 11 | [add-archive-deletion-recovery](../../openspec/changes/archive/2026-10-20-add-archive-deletion-recovery/proposal.md) | Individual delete offers 30-minute recovery, Recently deleted supports restore/purge, and bulk deletion defaults to permanent while sparing stars. | add-stars-and-archive-expiry | 5 |
| 12 | [add-history-search-and-export](../../openspec/changes/add-history-search-and-export/proposal.md) | Search covers retained command/output text; details show retention, and selected or all retained output can be copied/exported without a shell. | add-archive-deletion-recovery | 11 |
| 13 | [verify-and-package-menu-bar-terminal](../../openspec/changes/verify-and-package-menu-bar-terminal/proposal.md) | A clean-build local app bundle and run documentation accompany recorded lifecycle, retention, and resource acceptance evidence. | add-history-search-and-export | 5 |

## Original requirement coverage

Every original requirement is assigned to one successor delta. The Application quit contract has been intentionally revised to respect explicit detachment and normal terminal hangup behavior. Additional incremental contracts describe behavior before the full requirement is introduced. Two temporary guard requirements are explicitly MODIFIED by the draft change. Capability names are reused across the series; only the first change introducing each capability supplies its Purpose.

| Original capability | Original requirement | Successor change |
| --- | --- | --- |
| `archive-retention` | Seven-day archive expiry | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `archive-retention` | Star and unstar deadline reset | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `archive-retention` | Starred deletion protection | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `archive-retention` | Recoverable individual deletion | [add-archive-deletion-recovery](../../openspec/changes/archive/2026-10-20-add-archive-deletion-recovery/proposal.md) |
| `archive-retention` | Recently deleted section | [add-archive-deletion-recovery](../../openspec/changes/archive/2026-10-20-add-archive-deletion-recovery/proposal.md) |
| `archive-retention` | Bulk archive deletion | [add-archive-deletion-recovery](../../openspec/changes/archive/2026-10-20-add-archive-deletion-recovery/proposal.md) |
| `menu-bar-interface` | Menu bar popup access | [embed-interactive-terminal](../../openspec/changes/archive/2026-10-16-embed-interactive-terminal/proposal.md) |
| `menu-bar-interface` | Terminal layout and session controls | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `menu-bar-interface` | Recent archive and in-place history navigation | [add-history-and-session-reopening](../../openspec/changes/archive/2026-10-19-add-history-and-session-reopening/proposal.md) |
| `menu-bar-interface` | Status and unread completion | [automate-idle-session-lifecycle](../../openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/proposal.md) |
| `menu-bar-interface` | Expanded archive details | [add-history-search-and-export](../../openspec/changes/add-history-search-and-export/proposal.md) |
| `resource-management` | No per-archive running work | [embed-interactive-terminal](../../openspec/changes/archive/2026-10-16-embed-interactive-terminal/proposal.md) |
| `resource-management` | Bounded output handling | [add-history-search-and-export](../../openspec/changes/add-history-search-and-export/proposal.md) |
| `resource-management` | Consolidated deadlines and event-driven activity | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `resource-management` | Measured idle efficiency | [verify-and-package-menu-bar-terminal](../../openspec/changes/verify-and-package-menu-bar-terminal/proposal.md) |
| `session-history` | Durable session transcripts | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `session-history` | Fresh-shell continuation | [add-history-and-session-reopening](../../openspec/changes/archive/2026-10-19-add-history-and-session-reopening/proposal.md) |
| `session-history` | Last-command titles | [add-history-and-session-reopening](../../openspec/changes/archive/2026-10-19-add-history-and-session-reopening/proposal.md) |
| `session-history` | Search and output access | [add-history-search-and-export](../../openspec/changes/add-history-search-and-export/proposal.md) |
| `terminal-session-lifecycle` | User zsh configuration | [embed-interactive-terminal](../../openspec/changes/archive/2026-10-16-embed-interactive-terminal/proposal.md) |
| `terminal-session-lifecycle` | Idle dismissal | [automate-idle-session-lifecycle](../../openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/proposal.md) |
| `terminal-session-lifecycle` | Hidden command lifetime | [automate-idle-session-lifecycle](../../openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/proposal.md) |
| `terminal-session-lifecycle` | Keep idle | [automate-idle-session-lifecycle](../../openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/proposal.md) |
| `terminal-session-lifecycle` | Draft grace period and restoration | [preserve-drafts-and-grace-period](../../openspec/changes/archive/2026-10-20-preserve-drafts-and-grace-period/proposal.md) |
| `terminal-session-lifecycle` | Archive switching safety | [preserve-drafts-and-grace-period](../../openspec/changes/archive/2026-10-20-preserve-drafts-and-grace-period/proposal.md) |
| `terminal-session-lifecycle` | Close without saving | [add-stars-and-archive-expiry](../../openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/proposal.md) |
| `terminal-session-lifecycle` | Application quit | [track-shell-jobs-and-ownership](../../openspec/changes/archive/2026-10-16-track-shell-jobs-and-ownership/proposal.md) |

## Original task coverage

The original task checklist bundled multiple behaviors per checkbox. These references show where those responsibilities now live; successor task IDs are local to each change.

| Original task | Successor changes |
| --- | --- |
| 1.1 | `create-menu-bar-popup` |
| 1.2 | `prove-transcript-continuation` |
| 1.3 | `embed-interactive-terminal` |
| 1.4 | `track-shell-jobs-and-ownership` |
| 2.1 | `embed-interactive-terminal` |
| 2.2 | `track-shell-jobs-and-ownership` |
| 2.3 | `preserve-drafts-and-grace-period` |
| 2.4 | `automate-idle-session-lifecycle` |
| 2.5 | `preserve-drafts-and-grace-period` |
| 2.6 | `add-history-and-session-reopening`, `preserve-drafts-and-grace-period` |
| 2.7 | `track-shell-jobs-and-ownership`, `persist-session-transcripts`, `add-stars-and-archive-expiry` |
| 3.1 | `persist-session-transcripts` |
| 3.2 | `prove-transcript-continuation`, `persist-session-transcripts`, `add-history-search-and-export` |
| 3.3 | `prove-transcript-continuation` |
| 3.4 | `add-history-and-session-reopening`, `preserve-drafts-and-grace-period` |
| 3.5 | `add-history-and-session-reopening` |
| 3.6 | `persist-session-transcripts` |
| 4.1 | `add-stars-and-archive-expiry` |
| 4.2 | `add-stars-and-archive-expiry` |
| 4.3 | `add-archive-deletion-recovery` |
| 4.4 | `add-stars-and-archive-expiry` |
| 4.5 | `add-archive-deletion-recovery` |
| 4.6 | `add-archive-deletion-recovery` |
| 5.1 | `create-menu-bar-popup`, `embed-interactive-terminal` |
| 5.2 | `automate-idle-session-lifecycle`, `add-stars-and-archive-expiry` |
| 5.3 | `automate-idle-session-lifecycle` |
| 5.4 | `add-history-and-session-reopening` |
| 5.5 | `add-history-and-session-reopening`, `add-history-search-and-export` |
| 5.6 | `add-archive-deletion-recovery` |
| 5.7 | `add-history-search-and-export` |
| 6.1 | `automate-idle-session-lifecycle`, `verify-and-package-menu-bar-terminal` |
| 6.2 | `add-archive-deletion-recovery`, `verify-and-package-menu-bar-terminal` |
| 6.3 | `verify-and-package-menu-bar-terminal` |
| 6.4 | `embed-interactive-terminal`, `add-history-search-and-export`, `verify-and-package-menu-bar-terminal` |
| 6.5 | `verify-and-package-menu-bar-terminal` |

## Design decisions carried forward

- Native Swift/AppKit accessory app; isolated pinned SwiftTerm adapter and native PTY.
- One live session owner independent of popup visibility; no persistent helper.
- App-scoped zsh/ZLE integration preserves startup files, status, and hooks. Unknown integration retains work.
- Track attached foreground/background/suspended jobs; quit respects explicit detachment and hangup protection, and leaves unrelated terminals untouched.
- New session follows job tracking immediately; it confirms active-work replacement, and gains save-before-replacement when transcript storage lands.
- Saved text/color cells are installed directly above a fresh prompt in one continuous terminal; legacy fixture controls are parsed offline with effects suppressed. No historical command execution.
- Same logical session ID across continuations; drafts restore text/cursor without Enter.
- Versioned SQLite metadata, full-text search, append-only transcript chunks/checkpoints, user-only local storage.
- Durable archival before termination, interrupted-work recovery, and retryable cleanup.
- Shared deadline scheduling for drafts, archive expiry, and recovery; launch/wake reconciliation.
- Seven-day retention, permanent stars, fresh week on unstar, 30-minute manual recovery with remaining retention paused.
- Event-driven hidden operation, bounded buffers, paginated history, and measured resource use without an invented numeric budget.

The split preserved every original requirement. Current implementation progress is tracked in the per-change checklists and Kanban board; main specs are updated only through archival.
