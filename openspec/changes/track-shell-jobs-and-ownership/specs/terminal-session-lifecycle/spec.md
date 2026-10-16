## ADDED Requirements

### Requirement: Application quit
Explicitly quitting the app SHALL terminate all terminal processes it owns, including hidden running and Keep idle sessions. It SHALL NOT terminate unrelated kitty or other terminal processes.

#### Scenario: Quit with hidden work
- **WHEN** the user quits with a hidden running job
- **THEN** that job and its shell terminate and no helper continues them

### Requirement: Structured shell activity
The app SHALL distinguish starting, idle, running, and uncertain integration states using shell activity and job information. Silence or a visible prompt alone SHALL NOT prove idleness. Background and suspended work SHALL prevent disposable-idle classification.

#### Scenario: Prompt with background job
- **WHEN** a command starts a background or suspended job and returns to a prompt
- **THEN** the session remains non-disposable

### Requirement: Command metadata and uncertain state
The app SHALL capture executed command text, exit status, and working directory without changing user hook behavior or command results. Missing integration SHALL retain work and expose an explanation.

#### Scenario: Unavailable integration
- **WHEN** shell activity cannot be classified reliably
- **THEN** the app retains the session and explains its uncertain state
