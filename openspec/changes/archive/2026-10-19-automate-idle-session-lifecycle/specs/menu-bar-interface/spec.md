## ADDED Requirements

### Requirement: Status and unread completion
The menu bar icon SHALL distinguish running, successful completion, failed completion, and Keep idle. The popup SHALL provide corresponding text status rather than relying only on colour. Completion while hidden SHALL remain unread until that terminal session is opened; viewing History alone SHALL NOT acknowledge it. Running or completion status SHALL remain distinguishable when Keep idle is also enabled.

#### Scenario: Hidden command completes
- **WHEN** a hidden command returns a nonzero exit status
- **THEN** the icon indicates failed unread completion and the shell remains alive
- **WHEN** the user opens its terminal
- **THEN** the completion is acknowledged and its result remains readable

#### Scenario: Keep idle enabled after a save failure
- **WHEN** the user cancels a failed dismissal and enables Keep idle through the error popup
- **THEN** the terminal remains hidden and the menu bar icon indicates Keep idle
- **AND** running or unread completion status remains distinguishable when applicable

#### Scenario: History does not acknowledge completion
- **WHEN** the user views History without opening the terminal of a hidden completed session
- **THEN** its completion remains unread
- **AND** History browsing alone does not cancel a pending dismissal retirement
