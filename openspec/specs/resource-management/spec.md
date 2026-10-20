# resource-management Specification

## Purpose

Keep the terminal utility lightweight in the background even with hundreds of saved sessions and large command output.

## Requirements

### Requirement: No per-archive running work
Archived sessions SHALL NOT retain shells or individual polling tasks. When no live session exists, only the menu bar application SHALL remain resident, without a separate persistent session helper. Hidden terminals SHALL NOT continuously render.

#### Scenario: Hundreds of archives
- **WHEN** the popup is closed with hundreds of archived sessions and no live terminal
- **THEN** archive count does not create corresponding shell processes, redraw loops, or periodic polling loops

### Requirement: Hidden output draining
Hidden live sessions SHALL continue draining output without continuous rendering. In-memory display buffers SHALL be bounded. Durable output SHALL be limited to the newest 2,000 rendered rows and saved on command completion and explicit lifecycle save events; running output SHALL NOT trigger periodic persistence or unlimited transcript storage.

#### Scenario: Noisy hidden command
- **WHEN** a command produces output while its popup is hidden
- **THEN** the command completes without a blocked output pipe or an ever-growing display buffer
- **AND** completion automatically saves its retained output without opening the popup or ending the shell

### Requirement: Bounded transcript persistence
Live output SHALL be drained continuously into bounded display memory. Durable snapshots SHALL be saved on command completion and explicit lifecycle save events, without periodic checkpoints, continuous persistence polling, or saves triggered merely by ongoing output. Hiding a running command SHALL NOT trigger a save. Each saved session SHALL retain at most the newest 2,000 rendered rows, including captured screen rows. Save queues SHALL be bounded. Unlimited raw transcripts and historical page loading SHALL NOT be required.

#### Scenario: Large hidden output
- **WHEN** a running command emits a large log while hidden
- **THEN** output continues draining with bounded memory and no periodic or hide-triggered saves
- **WHEN** the command completes
- **THEN** its newest 2,000 rendered rows and colors are automatically saved without opening the popup

#### Scenario: Quiet running command
- **WHEN** a command runs without producing output
- **THEN** no recurring persistence work is scheduled merely because it is running

### Requirement: Consolidated deadlines and event-driven activity
Archive expiry and draft grace periods SHALL use one shared reschedulable scheduler for the nearest eligible deadline, with indexed archive-deadline lookup. There SHALL NOT be a second draft timer, per-archive timers, or polling loops. Recovery deadlines SHALL join the same scheduler when recovery is introduced. Cleanup SHALL process all overdue entries on launch, wake, and scheduled deadline handling. Changes to stars, activation protection, or deletion state SHALL update scheduling without continuous scanning. Deadline timestamps need not be unique; each reconciliation SHALL process all eligible overdue entries before scheduling the next deadline. Cleanup SHALL also reconcile before History is presented.

#### Scenario: Sleep across deadlines
- **WHEN** the Mac wakes after multiple archive and draft deadlines
- **THEN** overdue entries are processed together and the next deadline is scheduled

#### Scenario: Equal deadlines
- **WHEN** multiple eligible archives share the earliest expiry timestamp
- **THEN** one scheduler wakeup processes all overdue eligible archives and schedules the next deadline
