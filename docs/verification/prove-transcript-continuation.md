# Continuous terminal restoration proof

Verified on 17 October 2026 in a graphical macOS session using Swift 6.4, debug builds and the local SwiftTerm 1.20.0 distribution. This is a fixture proof and reusable restoration boundary; production persistence and archive navigation are separate increments.

## Result and reproduction

Reopening a saved `ls` session shows its command and listing immediately above a fresh usable prompt in one terminal. Saved and new output share native scrolling, selection and copy. There are no saved/live panes or pane labels, and unused screen padding does not separate the listing from the prompt. A multiline idle prompt is replaced in full rather than duplicated.

```sh
scripts/check-popup.sh --transcript-only
scripts/check-popup.sh --transcript-only --pause-for-visual-check
```

The second command runs assertions, then opens a clean `ls` continuation preview for 30 seconds. Type new commands into the prompt and select/copy across the original listing and new output. Automated assertions use a temporary listing directory and load the user’s real .zshrc before setting a deterministic multiline prompt. The visual preview uses the inherited environment, normal user startup configuration and prompt, and starts in the user’s home directory. It does not edit user startup files or kitty configuration. Test clipboard contents are restored afterward.

The test harness also starts an old ping and training-loop fixture, captures its output, and shuts it down before restoration. Neither that work nor saved touch/export/ping text is executed or resumed when its saved output is installed. A new shell reports the old variable unset and no jobs.

## Adapter and snapshot boundary

`TerminalAdapter.captureSnapshot()` returns immutable `RenderedSnapshot` data: at most the newest 2,000 rendered rows including captured screen rows, text/color runs with resolved 16-bit sRGB channels, meaningful cell extents, hard/soft wrap markers and a continuation row. The sequence initializer consumes a lazy stream with a fixed-size ring. Capture reads only the terminal's bounded tail, not a materialized transcript prefix.

App-owned temporary zsh hooks emit passive OSC 133 P prompt marks and C output marks; these do not move the cursor or change inline user hook output. These locate the beginning of an idle prompt, including multiline prompts, without parsing prompt strings or modifying user configuration. The continuation boundary excludes that old prompt and unused screen padding. For running or uncertain work, actual partial results remain visible and the fresh prompt follows them. Content painted below an application's cursor is retained too. Intentional blank hard lines remain intact.

`restoreSnapshot` accepts only a stopped, fresh terminal owner and defers installation until attachment establishes terminal dimensions. The snapshot installs structured text/color cells into the normal display buffer before shell startup. It does not feed stored bytes or synthesized escape sequences to the parser, copy parser state, or send historical data to the PTY. New shell startup output and the fresh prompt appear in the same surface. Historical data contains no environment, jobs, shell identity or input draft.

Source soft wraps are joined and rewrapped at the current terminal width; hard row boundaries remain. Further resizing uses normal native terminal reflow and updates the PTY. Installation retains at most 2,000 history rows even when wrapping expands the source. Normal live output, clear-screen and alternate-screen behavior subsequently apply as they do in an ordinary terminal. The live terminal's own limit remains 2,000 scrollback rows plus its screen.

### Dependency patch

The local SwiftTerm library is pinned to upstream revision `5d14406844143538cd8f8851d2d8a67c1fe443e5` (1.20.0), retaining its MIT license. `RenderedSnapshotAccess.swift` exposes row/cursor information, resolved native colors and direct cell installation. Three small upstream-file patches add a display-only `snapshotRGB` color, map it without consulting the fresh palette, and exclude it from image-placeholder interpretation. This preserves saved resolved colors exactly, including customized palette entries and dim/inverse mapping. The escape parser never creates this color variant.

`SwiftTermBuildInfo.swift` records fixed metadata for this pinned modified distribution. The package has no build-tool plugin or build-time host Git lookup. Its macOS library manifest copies shader source for SwiftTerm's existing runtime compilation fallback, so Apple's optional Metal compiler is unnecessary. See `Vendor/SwiftTerm/PROVENANCE.md` for the complete patch boundary and upgrade instructions. No dependency download or Package.resolved is required.

The isolated `OfflineSnapshotParser` exists only for legacy/adversarial fixtures. It has no session, PTY, system clipboard or URL/network capability. Its delegate denies clipboard reads/writes, sinks protocol replies and denies external callbacks. Only sanitized text and resolved colors cross into a fresh display; hyperlinks and image payloads do not.

## Acceptance evidence

The continuous-terminal native suite passes:

- Truecolor foreground/background, customized ANSI palettes, wide/combining Unicode and emoji are captured. A direct restoration round trip preserves non-byte-aligned 16-bit colors exactly. Hidden output changes to default colors are captured correctly.
- Normal/alternate transitions show available active content and discard the alternate screen after exit. A full-screen result below the captured cursor remains viewable.
- A 2,500-line fixture retains exactly 2,000 rows including its trailing blank cursor row. Installation of 2,000 very wide rows also retains no more than 2,000 rendered history rows after wrapping.
- Previously soft-wrapped text reflows at the restored width; intentional blank hard rows survive. Wide text and its colors survive another popup resize, and `stty size` observes the live PTY dimensions.
- OSC 52 read/write, terminal queries, notification/iTerm external controls and hyperlinks leave readable surrounding text without external effects. Direct cell installation produces zero parser-effect callbacks and leaves a clipboard sentinel unchanged.
- An actual shell runs `ls`, reaches a multiline idle prompt, and ends. Restoration shows its original listing immediately before the fresh prompt without a duplicated prompt or padding gap. Native selection/copy spans saved listing and fresh command output.
- Another restoration includes actual old ping/training output plus command-looking and adversarial text. New input remains usable without executing old commands, restoring variables, resuming jobs or creating the saved touch command's sentinel file. Restoration into an already-running shell is rejected.
- No truncation notice appears. All proof shells are stopped/reaped.

The 13 existing core tests pass after prompt integration. The full existing native popup regression suite passes, including confirmations, shell replacement, paste, resize, hidden output and cleanup. The debug app bundle builds and passes strict signature verification.

## Resource measurements

Run each size in its own native process to separate retained-memory use from AppKit/allocator warming:

```sh
scripts/check-popup.sh --transcript-measure 2000
scripts/check-popup.sh --transcript-measure 20000
scripts/check-popup.sh --transcript-measure 200000
```

Separate-process debug observations (RSS includes AppKit, parser and restored terminal; decimal MB):

| Streamed rows | Captured rows / UTF-8 bytes | Installed history rows | RSS before / retained MB | Stream seconds | Capture seconds | Restore seconds |
| --- | --- | --- | --- | --- | --- | --- |
| 2,000 | 2,000 / 160,000 | 1,999 | 37.39 / 58.08 | 0.028 | 0.287 | 0.042 |
| 20,000 | 2,000 / 160,000 | 1,999 | 37.47 / 58.25 | 0.266 | 0.290 | 0.042 |
| 200,000 | 2,000 / 160,000 | 1,999 | 37.49 / 58.21 | 2.611 | 0.274 | 0.042 |

The captured trailing blank cursor row is replaced by the fresh prompt, so 1,999 old rows are installed in this newline-ended fixture. A hundredfold input increase leaves retained RSS and captured text size approximately constant. Stream consumption grows with input; bounded capture and restoration remain similar.

The output-only sequence converter independently retains exactly 2,000 rows / 30,000 UTF-8 bytes and installs 2,000 rows at every size. Consumption was 0.008 / 0.084 / 0.851 seconds; restoration 0.025 seconds at all three sizes. Total RSS after both phases was 65.47 / 65.47 / 65.45 MB. The source is lazy: no entire input history string or array is constructed. Same-process runs also pass; fresh-process measurements are used for retained-memory comparisons.

These are observations, not universal budgets. Width, grapheme content and color-run count affect retained memory; a row cap is not an absolute byte ceiling. Native font fallback affects glyph appearance. Only text, hard/soft row boundaries and resolved foreground/background colors are restored; styles/decorations, cursor/application state, links and images are outside the snapshot contract.

## Integration and follow-up

The persistence, reopening and search/export plans now describe the continuous surface. Before implementation they must reconcile the actual APIs with the resulting main specs:

- Persistence needs a versioned bounded durable codec for rows/runs, meaningful extents, wrap flags and continuation boundaries. Capture after final drain, preserve retryable save-before-replacement semantics, and index only retained text. Keep snapshot refresh queues bounded. No raw replay belongs in the fresh parser.
- Reopening must create a fresh adapter before installation, use the saved directory/home fallback, preserve logical identity and atomically replace one entry on rearchival. Native terminal content already combines retained old and new output; avoid concatenating the old snapshot again and duplicating rows.
- Search/export use current retained text and replacement indexes. Snapshot-only inspection/export must not start a shell, while an activated session uses shared native selection. Wide soft-wrapped output should export readable text with hard line breaks rather than terminal controls.

Normal user startup configuration still runs. Reopening is visual continuation with fresh runtime state; hiding an existing live session retains its original runtime under the existing lifecycle. Production archives and persistence remain separate work. Archive this proof only after its acceptance checks pass.

## Final verification before archival

On 17 October 2026, the transcript-only native suite passed with the user .zshrc loaded before assertion prompt overrides. The full native popup regression suite also passed, and all 13 core tests passed with zero failures. Native suites required desktop access; restricted-session launches failed before assertions, while desktop-access launches completed successfully. The main session-history spec was checked against all five delta requirements and strict spec validation passed.
