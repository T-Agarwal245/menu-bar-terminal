## Why

Saved terminal output lets users revisit previous results after a shell ends. Prove that bounded colored output can be displayed safely in one continuous terminal surface with a fresh shell before building durable history around it.

## What Changes

- Demonstrate restoration of the most recent 2,000 rendered rows, preserving text and foreground/background colors without a truncation notice. Follow normal terminal behavior for temporary full-screen applications.
- Show saved command/output text in the same terminal surface directly above a fresh interactive zsh prompt, with one scroll and selection model and no saved/live pane labels. Reopening after ls must look like continuing that terminal.
- Restore output only: never rerun old commands, resume processes, or restore shell variables or other shell runtime state.
- Verify safe rendering, selection/copy within saved output, resizing, and bounded memory without unlimited history or incremental loading.
- Include the approved local SwiftTerm snapshot API patch for rendered-row count, resolved colors and safe direct cell installation, retaining upstream provenance.
- Deliver a reusable adapter boundary and fixture harness. Production persistence and archive navigation remain later increments.

## Dependencies and completion

Sequence: **05 of 13**. Implement and archive prerequisites first: `add-new-session-action`.

Completion demonstration: A reproducible harness restores up to 2,000 colored rows immediately above a working fresh prompt in one terminal surface, with no historical effects or restarted work.

See [the series roadmap](../../../docs/planning/README.md) for ordering. The persistence, reopening, and search/export plans follow this bounded-output contract.

## Capabilities

### New Capabilities

- `session-history`: Safe viewing of bounded saved colored output alongside a fresh shell.

### Modified Capabilities

None.

## Impact

Future implementation affects the native macOS terminal adapter, a saved-output presentation region, verification fixtures, and build/run documentation. The app already uses SwiftTerm 1.20.0 with a bounded live display buffer. Preserve kitty and user shell configuration. This proof adds fixture and adapter code, including the approved local dependency patch, without production storage.
