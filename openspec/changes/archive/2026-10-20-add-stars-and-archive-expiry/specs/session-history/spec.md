## ADDED Requirements

### Requirement: Durable session transcripts
Archives SHALL persist commands, output, last working directory, star state, execution result, timestamps, and any saved draft across app restarts. Expired or Recently deleted sessions SHALL NOT appear in ordinary history or Reopen last.

#### Scenario: Inspect after restart
- **WHEN** the app restarts with an unexpired archive
- **THEN** its saved commands and output remain available without a resident shell

### Requirement: Star preserves archive eligibility rules
Star SHALL protect eligible saved content without making an untouched empty session archive-eligible. An empty session with Star enabled SHALL NOT create an empty History or Reopen last entry merely because it is replaced, retired, or recovered. Reopening eligible content SHALL preserve its Star state.

#### Scenario: Replace an untouched starred session
- **WHEN** an untouched session with no completed command, retained history, or reliable nonempty idle draft is starred and replaced
- **THEN** no empty History entry is created and Reopen last remains unchanged
