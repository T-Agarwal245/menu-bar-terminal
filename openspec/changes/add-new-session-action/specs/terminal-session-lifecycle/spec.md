## ADDED Requirements

### Requirement: Explicit new session replacement
New session SHALL replace a reliably idle session with a fresh shell and a new session identity. Active or uncertain sessions SHALL require confirmation before stopping attached work; waiting for input, background jobs, and suspended jobs SHALL count as active work. An unsubmitted command draft SHALL require confirmation before being discarded, even when no job is running; uncertain draft state SHALL also require confirmation. Cancellation SHALL preserve the current session, work, and unsubmitted draft. Replacement SHALL respect the Application quit requirement's detachment and hangup-protection semantics and SHALL NOT affect unrelated terminals. Before durable transcript storage is introduced, replacement SHALL NOT claim that old output was archived.

#### Scenario: Replace idle session
- **WHEN** the user selects New session at a reliably idle prompt with no unsubmitted draft
- **THEN** the old shell ends and a fresh shell with a new identity appears without restarting the app

#### Scenario: Confirm replacement of running work
- **WHEN** the user selects New session while attached work runs or waits for input
- **THEN** the app asks before stopping that work
- **AND** confirmation ends the current attached session using terminal shutdown semantics and starts a fresh one

#### Scenario: Cancel replacement
- **WHEN** the user cancels the replacement confirmation
- **THEN** the existing session identity, output, and work remain intact

#### Scenario: Confirm replacement with an unsubmitted draft
- **WHEN** the user selects New session with an unsubmitted command draft and no running job
- **THEN** the app asks before discarding the draft
- **AND** confirmation replaces the session with a fresh shell and a new identity

#### Scenario: Cancel replacement with an unsubmitted draft
- **WHEN** the user cancels New session confirmation while an unsubmitted command draft is present
- **THEN** the existing session identity, output, work, and draft remain intact

#### Scenario: Uncertain draft state
- **WHEN** the app cannot reliably determine whether an unsubmitted draft is present and the user selects New session
- **THEN** the app asks for confirmation rather than assuming the draft is empty

#### Scenario: Uncertain activity
- **WHEN** integration cannot reliably classify the session and the user selects New session
- **THEN** the app asks for confirmation rather than assuming it is idle

#### Scenario: Hide active work
- **WHEN** the user clicks outside while a command runs or waits for input
- **THEN** the popup hides and the same session remains alive without replacement
