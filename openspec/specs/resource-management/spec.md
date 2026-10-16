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
Hidden live sessions SHALL continue draining output without continuous rendering. In-memory display buffers SHALL be bounded; durable access to complete output is added by transcript persistence.

#### Scenario: Noisy hidden command
- **WHEN** a command produces output while its popup is hidden
- **THEN** the command completes without a blocked output pipe or an ever-growing display buffer
