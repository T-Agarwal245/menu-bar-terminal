## Purpose

Manage real shell sessions independently of popup visibility while preserving work and releasing disposable idle shells.

## ADDED Requirements

### Requirement: User zsh configuration
Each fresh terminal SHALL run interactive zsh with the user's normal startup configuration, including .zshrc. App-specific integration SHALL NOT require persistent changes to the user's zsh or kitty configuration.

#### Scenario: New terminal
- **WHEN** a new shell starts
- **THEN** the user's configured aliases and prompt are available

### Requirement: Interactive terminal input and resize
The popup SHALL host one interactive terminal with input, output, selection, copy, and resize support. Hiding and reopening SHALL retain that same live shell until automatic archival is introduced.

#### Scenario: Interact across dismissal
- **WHEN** the user runs a command, hides the popup, and reopens it
- **THEN** the same shell and its output remain usable
