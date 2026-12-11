## ADDED Requirements

### Requirement: Expanded archive details
History SHALL offer a separate Details action while retaining title-click reopening. Details SHALL use the same outer popup dimensions and show the full last-command title, directory, archive time, retained colored output with selection/copy, and Copy all, Export text, Reopen, and Back actions. Inspection SHALL NOT activate a shell or interrupt the current command. The deletion countdown SHALL appear only in Details, not on History rows. Starred details SHALL indicate indefinite retention. Back SHALL restore the previous History query, results, and scroll position, reflecting intervening archive changes without resetting navigation for surviving results. History and search SHALL remain continuous scrollable lists without page controls.

#### Scenario: Inspect archive deadline
- **WHEN** the user opens an unstarred archive's Details
- **THEN** its retained output, metadata, and remaining retention are shown without executing or reopening it
- **AND** the current shell continues unchanged

#### Scenario: Return to filtered History
- **WHEN** the user opens Details from a scrolled search result list and selects Back
- **THEN** the same query, results, and scroll position are restored, subject to archive changes that occurred during inspection

#### Scenario: Inspect starred archive
- **WHEN** Details is opened for a starred archive
- **THEN** retention is shown as indefinite

### Requirement: Search result snippets
Each search result SHALL show a short matching snippet beneath its command title, highlighting the matching text while preserving original case and punctuation. Snippets SHALL come only from the archive's current retained command/output text and explain the match without requiring Details or shell activation. A command-only match MAY show retained command text as its snippet. Highlighting SHALL correspond to the matcher, including noncontiguous characters for abbreviation matches.

#### Scenario: Understand an output match
- **WHEN** a result matches retained output rather than its command title
- **THEN** a short output snippet beneath the title shows the match with matching text highlighted
- **AND** the archive is not reopened

#### Scenario: Explain an abbreviation match
- **WHEN** `trn los` matches retained `training loss`
- **THEN** the snippet preserves `training loss` and highlights the corresponding matched characters
