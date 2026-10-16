## ADDED Requirements

### Requirement: Conservative initial archive activation
Archive activation SHALL be blocked while work is running, uncertain, or contains an unsubmitted draft. Otherwise a used source session SHALL be durably archived before replacement, with an informational warning; an untouched blank session SHALL be replaced directly. Fetching or saving failures SHALL leave the source usable.

#### Scenario: Switch safely
- **WHEN** an archive is selected from a used, safely idle session
- **THEN** the source is saved before the target opens and the transition is explained
