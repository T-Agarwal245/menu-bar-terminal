## ADDED Requirements

### Requirement: Bounded transcript persistence
Live output SHALL be drained continuously and saved as periodically refreshed bounded colored snapshots with bounded queues. Each saved session SHALL retain at most the newest 2,000 rendered rows, including captured screen rows. Unlimited raw transcripts and historical page loading SHALL NOT be required.

#### Scenario: Large output persistence
- **WHEN** a hidden command emits a large log
- **THEN** its newest 2,000 rendered rows and colors are saved while retained memory and storage do not grow with the entire log's row count
