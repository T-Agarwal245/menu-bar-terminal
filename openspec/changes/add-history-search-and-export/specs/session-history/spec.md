## ADDED Requirements

### Requirement: Search and output access
History SHALL search only command text and output present in the retained content of eligible archives. Discarded rows and superseded snapshot content SHALL NOT remain searchable. Users SHALL be able to copy selected output, copy all retained output (at most 2,000 rendered rows), and export it as a text file. These actions SHALL NOT require a shell to run or old commands to execute.

#### Scenario: Find a training result
- **WHEN** the user searches a metric printed by a prior training command
- **THEN** the matching saved session is discoverable and its output can be inspected and exported

#### Scenario: Discarded and replaced output
- **WHEN** old rows fall outside the retained 2,000-row tail or a continued session replaces its saved snapshot
- **THEN** search, copy-all, and export use only the current retained content
- **AND** no truncation notice or disclaimer is shown
