## ADDED Requirements

### Requirement: Durable session transcripts
Archives SHALL persist commands, output, last working directory, star state, execution result, timestamps, and any saved draft across app restarts. Expired or Recently deleted sessions SHALL NOT appear in ordinary history or Reopen last.

#### Scenario: Inspect after restart
- **WHEN** the app restarts with an unexpired archive
- **THEN** its saved commands and output remain available without a resident shell
