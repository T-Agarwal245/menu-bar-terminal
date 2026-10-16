# menu-bar-interface Specification

## Purpose

Provide a compact menu bar terminal with direct access to recent work and history without ordinary terminal windows.

## Requirements

### Requirement: Native popup foundation
The app SHALL provide a menu bar icon and an anchored popup without a Dock entry or ordinary window. Icon activation SHALL toggle the popup; outside clicks SHALL dismiss it. An opening request during startup SHALL open the popup once ready without another activation. Opening from another active app SHALL give the popup keyboard focus. Until terminal integration, the popup SHALL clearly identify itself as a placeholder.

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
