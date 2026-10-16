## Purpose

Preserve useful terminal output as searchable local history that can be extended using a fresh interactive shell.

## ADDED Requirements

### Requirement: Safe historical rendering
Historical output SHALL be reconstructed without executing old commands, writing to the new PTY, changing the clipboard, answering old terminal queries, or making external requests.

#### Scenario: Historical control sequence
- **WHEN** a saved transcript contains clipboard or terminal-query sequences
- **THEN** its readable output is restored without performing historical side effects

### Requirement: Incremental continuation surface
The terminal adapter SHALL demonstrate styled historical output above a fresh working zsh prompt in one scrollable surface with selection, copy, resizing, and incremental loading. This change delivers a reusable adapter and verification harness; archive navigation is introduced separately.

#### Scenario: Large history fixture
- **WHEN** a large styled fixture is loaded and the user runs a new command beneath it
- **THEN** old output remains readable and selectable, the new shell receives only new input, and display memory does not scale with all stored output
