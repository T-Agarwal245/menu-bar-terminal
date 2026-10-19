## ADDED Requirements

### Requirement: Bounded transcript persistence
Live output SHALL be drained continuously into bounded display memory. Durable snapshots SHALL be saved on command completion and explicit lifecycle save events, without periodic checkpoints, continuous persistence polling, or saves triggered merely by ongoing output. Hiding a running command SHALL NOT trigger a save. Each saved session SHALL retain at most the newest 2,000 rendered rows, including captured screen rows. Save queues SHALL be bounded. Unlimited raw transcripts and historical page loading SHALL NOT be required.

#### Scenario: Large hidden output
- **WHEN** a running command emits a large log while hidden
- **THEN** output continues draining with bounded memory and no periodic or hide-triggered saves
- **WHEN** the command completes
- **THEN** its newest 2,000 rendered rows and colors are automatically saved without opening the popup

#### Scenario: Quiet running command
- **WHEN** a command runs without producing output
- **THEN** no recurring persistence work is scheduled merely because it is running

## MODIFIED Requirements

### Requirement: Hidden output draining
Hidden live sessions SHALL continue draining output without continuous rendering. In-memory display buffers SHALL be bounded. Durable output SHALL be limited to the newest 2,000 rendered rows and saved on command completion and explicit lifecycle save events; running output SHALL NOT trigger periodic persistence or unlimited transcript storage.

#### Scenario: Noisy hidden command
- **WHEN** a command produces output while its popup is hidden
- **THEN** the command completes without a blocked output pipe or an ever-growing display buffer
- **AND** completion automatically saves its retained output without opening the popup or ending the shell
