# menu-bar-interface Specification

## Purpose

Provide a compact menu bar terminal with direct access to recent work and history without ordinary terminal windows.

## Requirements

### Requirement: Native popup foundation
The app SHALL provide a menu bar icon and an anchored popup without a Dock entry or ordinary window. Icon activation SHALL open the popup without closing an already open popup; outside clicks SHALL dismiss it. An opening request during startup SHALL open the popup once ready without another activation. Opening from another active app SHALL give the terminal keyboard focus.

#### Scenario: Toggle placeholder popup
- **WHEN** the user clicks the menu bar icon and then clicks outside
- **THEN** the popup opens, receives focus, and dismisses without leaving an ordinary window

#### Scenario: Activate immediately after launch
- **WHEN** the user clicks the icon or invokes the registered shortcut before initial menu bar setup has completed
- **THEN** that request opens the popup once presentation is possible, without requiring another activation

#### Scenario: Open from another application
- **WHEN** another application has focus and the user activates the popup
- **THEN** the popup appears and receives keyboard focus without requiring the menu bar app to have been active beforehand

### Requirement: Configurable popup shortcut
The app SHALL offer a configurable global keyboard shortcut to toggle its popup, persist the choice across launches, and explain registration conflicts.

#### Scenario: Use saved shortcut
- **WHEN** the user configures an available shortcut, restarts the app, and invokes it
- **THEN** the popup toggles using the saved shortcut

### Requirement: Menu bar popup access
The app SHALL present a terminal popup anchored to its menu bar icon without an ordinary standalone terminal window or Dock entry. Clicking the icon SHALL open the popup without closing an already open popup. A configurable global keyboard shortcut SHALL toggle it. Only clicking outside or invoking that shortcut SHALL dismiss it according to session lifecycle rules. Escape SHALL NOT dismiss it in any context, and there SHALL be no popup Close button. Escape SHALL reach the focused terminal program; during shortcut recording it SHALL cancel recording while leaving the popup open.

#### Scenario: Toggle popup
- **WHEN** the user invokes the icon or configured shortcut while the popup is hidden
- **THEN** the popup opens and gives keyboard focus to the terminal
- **WHEN** the user invokes the shortcut again or clicks outside
- **THEN** the popup dismisses without unconditionally terminating its session

#### Scenario: Escape remains terminal input
- **WHEN** the terminal has focus and the user presses Escape
- **THEN** the terminal receives Escape and the popup stays open

#### Scenario: Cancel shortcut recording
- **WHEN** the user presses Escape during shortcut recording
- **THEN** recording stops and the popup stays open

#### Scenario: Click the already-open icon
- **WHEN** the popup is open and the user clicks its menu bar icon
- **THEN** the popup remains open
