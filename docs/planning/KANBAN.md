# Menu Bar Terminal — Kanban

The original single change has been replaced by 13 ordered increments. The popup foundation, interactive terminal, and shell job tracking are **Archived**; increments 01–11 are **Archived**, and increment 12 is **Done** and awaits archival, and increment 13 remains **Backlog**. Planning completion does not mean implementation completion.

[Roadmap, dependencies, and original-scope coverage](docs/planning/README.md) · [Original plan reference](docs/planning/original-build-menu-bar-terminal/proposal.md)

**01 — create-menu-bar-popup** and **02 — embed-interactive-terminal** are archived. **03 — track-shell-jobs-and-ownership** is also archived. **04 — add-new-session-action** is also archived. **05 — prove-transcript-continuation** is implemented, verified, and archived. Implement, verify, and archive each prerequisite before beginning its successor. Each linked task checklist is the source of implementation progress.

| Order | Change / task checklist | Depends on | Backlog tasks | Status |
| --- | --- | --- | --- | --- |
| 01 | [create-menu-bar-popup](openspec/changes/archive/2026-10-16-create-menu-bar-popup/tasks.md) | None | 0 | Archived |
| 02 | [embed-interactive-terminal](../../openspec/changes/archive/2026-10-16-embed-interactive-terminal/tasks.md) | create-menu-bar-popup | 0 | Archived |
| 03 | [track-shell-jobs-and-ownership](openspec/changes/archive/2026-10-16-track-shell-jobs-and-ownership/tasks.md) | embed-interactive-terminal | 0 | Archived |
| 04 | [add-new-session-action](../../openspec/changes/archive/2026-10-17-add-new-session-action/tasks.md) | track-shell-jobs-and-ownership | 0 | Archived |
| 05 | [prove-transcript-continuation](openspec/changes/archive/2026-10-17-prove-transcript-continuation/tasks.md) | add-new-session-action | 0 | Archived |
| 06 | [persist-session-transcripts](openspec/changes/archive/2026-10-19-persist-session-transcripts/tasks.md) | prove-transcript-continuation | 0 | Archived |
| 07 | [add-history-and-session-reopening](openspec/changes/archive/2026-10-19-add-history-and-session-reopening/tasks.md) | persist-session-transcripts | 0 | Archived |
| 08 | [automate-idle-session-lifecycle](openspec/changes/archive/2026-10-19-automate-idle-session-lifecycle/tasks.md) | add-history-and-session-reopening | 0 | Archived |
| 09 | [preserve-drafts-and-grace-period](openspec/changes/archive/2026-10-20-preserve-drafts-and-grace-period/tasks.md) | automate-idle-session-lifecycle | 0 | Archived |
| 10 | [add-stars-and-archive-expiry](openspec/changes/archive/2026-10-20-add-stars-and-archive-expiry/tasks.md) | preserve-drafts-and-grace-period | 0 | Archived |
| 11 | [add-archive-deletion-recovery](openspec/changes/archive/2026-10-20-add-archive-deletion-recovery/tasks.md) | add-stars-and-archive-expiry | 0 | Archived |
| 12 | [add-history-search-and-export](openspec/changes/add-history-search-and-export/tasks.md) | add-archive-deletion-recovery | 0 | Done |
| 13 | [verify-and-package-menu-bar-terminal](openspec/changes/verify-and-package-menu-bar-terminal/tasks.md) | add-history-search-and-export | 5 | Backlog |

## Status guide

- **Backlog:** implementation has not started.
- **In progress:** actively implementing this change.
- **Review / verification:** implementation exists; acceptance checks remain.
- **Done:** implementation and specified verification pass; archive before dependent work begins.

Keep this manual board and the per-change checklists in sync. The popup foundation and interactive terminal are complete. Job tracking is complete and archived. Persistence is implemented, verified, and archived. History, automatic idle lifecycle, and draft preservation are also implemented, verified, and archived. Stars and archive expiry are implemented, verified, and archived. Archive deletion recovery is implemented, verified, and archived. History search, Details, and export are implemented and verified. Archive add-history-search-and-export before starting final verification and packaging.
