## Purpose

Keep the terminal utility lightweight in the background even with hundreds of saved sessions and large command output.

## ADDED Requirements

### Requirement: No per-archive running work
Archived sessions SHALL NOT retain shells or individual polling tasks. When no live session exists, only the menu bar application SHALL remain resident, without a separate persistent session helper. Hidden terminals SHALL NOT continuously render.

#### Scenario: Hundreds of archives
- **WHEN** the popup is closed with hundreds of archived sessions and no live terminal
- **THEN** archive count does not create corresponding shell processes, redraw loops, or periodic polling loops

### Requirement: Bounded output handling
The app SHALL continuously drain active terminal output while hidden, persist large output incrementally, and keep terminal display memory bounded rather than loading all saved transcripts. Older output SHALL remain accessible through incremental loading and export. Archival failure SHALL NOT silently discard a live session's output.

#### Scenario: Verbose hidden training job
- **WHEN** a hidden command writes a large log
- **THEN** it can continue producing output, output is written to disk, and memory does not grow in proportion to the entire log

### Requirement: Consolidated deadlines and event-driven activity
Archive expiry, recovery deletion, and draft grace periods SHALL be managed through recorded deadlines with consolidated scheduling, not one repeating timer per session. Cleanup SHALL process all overdue entries on launch, wake, and scheduled deadline handling. Changes to stars or deletion state SHALL update scheduling without continuous scanning.

#### Scenario: Sleep across deadlines
- **WHEN** the Mac wakes after multiple archive and recovery deadlines
- **THEN** overdue entries are processed together and the next deadline is scheduled

### Requirement: Measured idle efficiency
Implementation validation SHALL report idle CPU activity, wakeups, resident memory, and resource recovery after repeated terminal openings. It SHALL separately measure idle state, retained shells, and a noisy hidden command so command costs are not mistaken for app overhead.

#### Scenario: Lifecycle resource verification
- **WHEN** multiple sessions are opened and archived and the popup is dismissed
- **THEN** verification demonstrates terminated shells and released terminal rendering resources and records idle measurements
