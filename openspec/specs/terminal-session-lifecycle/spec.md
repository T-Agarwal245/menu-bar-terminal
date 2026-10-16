# terminal-session-lifecycle Specification

## Purpose

Manage real shell sessions independently of popup visibility while preserving work and releasing disposable idle shells.

## Requirements

### Requirement: User zsh configuration
Each fresh terminal SHALL run interactive zsh with the user's normal startup configuration, including .zshrc. App-specific integration SHALL NOT require persistent changes to the user's zsh or kitty configuration.

#### Scenario: New terminal
- **WHEN** a new shell starts
- **THEN** the user's configured aliases and prompt are available

### Requirement: Interactive terminal input and resize
The popup SHALL host one interactive terminal with input, output, selection, copy, clipboard paste, and resize support. Command–V and Edit > Paste SHALL paste clipboard text into the focused terminal, including Unicode and multiline text, and SHALL respect the terminal program’s bracketed-paste mode. Hiding and reopening SHALL retain that same live shell until automatic archival is introduced.

#### Scenario: Interact across dismissal
- **WHEN** the user runs a command, hides the popup, and reopens it
- **THEN** the same shell and its output remain usable

#### Scenario: Paste clipboard text
- **WHEN** the terminal has focus and the user invokes Command–V or Edit > Paste with text on the clipboard
- **THEN** the foreground terminal program receives that text, including Unicode and line breaks, using bracketed-paste framing when enabled
- **AND** the popup stays open and retains terminal focus

#### Scenario: Paste after reopening or replacement
- **WHEN** the user reopens a hidden session or receives a fresh session after shell exit
- **THEN** clipboard paste remains available through the same keyboard shortcut and menu action

### Requirement: Replace an explicitly exited session
When exit ends the app-owned session shell, the app SHALL drain remaining output, reap that shell, and immediately start a fresh terminal session with a new identity in the same popup, preserving popup visibility. Before durable transcript storage exists, this transition SHALL NOT claim to archive the ended session. Exiting a nested shell or a rejected exit that leaves the session shell alive SHALL NOT replace the session. App shutdown SHALL NOT start a replacement shell.

#### Scenario: Exit the session shell
- **WHEN** exit terminates the app-owned session shell while the popup is open
- **THEN** a fresh terminal prompt appears in the same open popup without another activation

#### Scenario: Exit a nested shell
- **WHEN** exit returns from a nested shell to the still-running session shell
- **THEN** the same session remains active without replacement
