## ADDED Requirements

### Requirement: Bounded transcript persistence
Live output SHALL be streamed to disk with bounded queues and display checkpoints. Loading stored output SHALL use incremental chunks rather than all transcripts at once.

#### Scenario: Large output persistence
- **WHEN** a hidden command emits a large log
- **THEN** the complete output is stored while memory remains bounded
