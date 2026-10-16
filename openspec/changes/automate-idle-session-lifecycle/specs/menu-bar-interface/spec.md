## ADDED Requirements

### Requirement: Status and unread completion
The menu bar icon SHALL distinguish running, successful completion, failed completion, and Keep idle. The popup SHALL provide corresponding text status rather than relying only on colour. Completion while hidden SHALL remain unread until that terminal session is opened; viewing History alone SHALL NOT acknowledge it. Running or completion status SHALL remain distinguishable when Keep idle is also enabled.

#### Scenario: Hidden command completes
- **WHEN** a hidden command returns a nonzero exit status
- **THEN** the icon indicates failed unread completion and the shell remains alive
- **WHEN** the user opens its terminal
- **THEN** the completion is acknowledged and its result remains readable
