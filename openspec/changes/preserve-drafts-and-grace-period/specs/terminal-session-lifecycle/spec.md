## ADDED Requirements

### Requirement: Draft grace period and restoration
A dismissed idle session with an unsubmitted command and Keep idle disabled SHALL remain live for five uninterrupted minutes hidden. Reopening SHALL cancel that timeout and preserve the same shell and draft. On timeout the app SHALL save output, directory, draft text and cursor position, and end the shell. Reopening the archive SHALL restore the draft into a fresh prompt without executing it. Active work SHALL take precedence over this timeout.

#### Scenario: Resume before timeout
- **WHEN** the user returns four minutes after dismissing a partially typed command
- **THEN** the original shell and unfinished command are present

#### Scenario: Resume after timeout
- **WHEN** the user returns after the hidden draft was archived at five minutes
- **THEN** the archive can reopen with a fresh shell and the unfinished command ready for editing, without execution

### Requirement: Archive switching safety
Opening an archive through History or Reopen last SHALL be disabled while the current session has active work or Keep idle enabled. Otherwise a current draft or session with executed commands SHALL be archived before switching, with a small warning explaining that transition. A fresh empty session SHALL be replaced directly. A starred current session SHALL retain its star when archived.

#### Scenario: Switching is blocked
- **WHEN** the current session is running a command or has Keep idle enabled
- **THEN** archive activation is unavailable with an explanation, while browsing history remains available

#### Scenario: Switching from an idle session
- **WHEN** the user activates an archive from an idle session containing commands or a draft
- **THEN** a small warning explains that the current session will be archived and it is saved before the selected archive opens

## MODIFIED Requirements

### Requirement: Conservative initial archive activation
Archive activation SHALL be blocked while work is running, uncertain, or Keep idle is enabled. Otherwise a used source or captured draft SHALL be durably archived before replacement, with an informational warning; an untouched blank session SHALL be replaced directly. Fetching or saving failures SHALL leave the source usable.

#### Scenario: Switch from captured draft
- **WHEN** an archive is selected while the current safely idle session contains a captured draft
- **THEN** the draft and source are saved before the target opens and the transition is explained

### Requirement: Conservative draft retention before capture
An unsubmitted draft SHALL follow the five-minute grace rule when capture is reliable. Unknown or failed draft integration SHALL retain the shell and block archive activation rather than risk losing input.

#### Scenario: Draft capture becomes uncertain
- **WHEN** the app cannot reliably capture the current editable buffer
- **THEN** the session remains live without destructive timeout or switching

### Requirement: Explicit exit bypasses draft grace
Explicit session-shell exit SHALL cancel any pending draft deadline and immediately archive the ended session before replacement, regardless of Keep idle, draft grace, or other retention flags. Reliably captured draft metadata SHALL be saved where applicable without waiting for the grace period. A cancelled or stale deadline SHALL NOT affect the replacement session. Archival failures SHALL preserve the ended transcript for retry as specified by durable storage.

#### Scenario: Exit before grace expires
- **WHEN** the session shell explicitly exits while its hidden-draft grace deadline is pending
- **THEN** the deadline is cancelled, the session is immediately archived and replaced, and the old deadline cannot affect the new session
