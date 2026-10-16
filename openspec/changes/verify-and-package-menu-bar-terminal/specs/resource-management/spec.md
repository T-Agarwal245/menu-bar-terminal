## ADDED Requirements

### Requirement: Measured idle efficiency
Implementation validation SHALL report idle CPU activity, wakeups, resident memory, and resource recovery after repeated terminal openings. It SHALL separately measure idle state, retained shells, and a noisy hidden command so command costs are not mistaken for app overhead.

#### Scenario: Lifecycle resource verification
- **WHEN** multiple sessions are opened and archived and the popup is dismissed
- **THEN** verification demonstrates terminated shells and released terminal rendering resources and records idle measurements
