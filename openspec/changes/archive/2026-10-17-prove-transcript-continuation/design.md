## Context

See proposal.md for motivation and dependencies. The app already has a SwiftTerm 1.20.0 adapter, a real zsh backend, and a live display buffer capped at 2,000 scrollback rows plus its screen. The existing parser can send protocol replies to the live PTY, so saved output must not be replayed through that path.

This proof precedes production transcript storage. Fixture snapshots are sufficient to demonstrate the reusable boundary.

## Goals / Non-Goals

**Goals:** Safely restore a bounded colored view of previous output while keeping a fresh shell usable; provide a fixture-based compatibility result for later persistence integration.

**Non-Goals:** Unlimited transcripts, paging, exact interactive full-screen restoration, shell-variable restoration, command replay, process restart/resumption, production archive storage/navigation, or changes to user shell/kitty files. Hiding the popup continues to retain live work under the existing lifecycle; restoring saved output is distinct from unhiding a live session.

## Decisions

### 1. Use bounded rendered snapshots rather than raw escape-sequence replay

Represent saved output as at most the newest 2,000 rendered rows of text with foreground/background color runs. The saved-row cap includes whichever screen rows are captured; it is not 2,000 historical rows plus an extra saved screen. The live terminal keeps its existing independent display limit.

Capture resolved display content and colors rather than executable terminal byte streams. Preserve resolved colors so palette changes do not reinterpret saved appearance. Snapshot conversion must retain only the bounded tail rather than accumulating the entire transcript. Follow normal terminal buffer behavior: full-screen programs contribute only content available at capture time, not a resumable interactive application. When an alternate screen has been discarded on application exit, do not reconstruct it. A parser used for legacy/adversarial fixtures must run offline with all effect callbacks denied and no PTY connection.

Raw replay into the live emulator is rejected because terminal queries and controls could affect the new session. Plain text alone is rejected because retaining colors is part of the agreed behavior.

### Adapter compatibility patch

The user approved a small local SwiftTerm API patch after inspection found that the pinned 1.20.0 package keeps its palette and color resolver internal. Vendor the pinned library sources with upstream license and revision provenance, retaining its library resources and fixed build metadata. Expose active-buffer row count/cursor location and resolved colors, plus safe installation of text/color cells into a fresh display buffer. Preserve resolved 16-bit sRGB values with a display-only snapshot color attribute that the escape parser cannot create. Do not approximate customized palette colors or inspect private storage through reflection. Keep the patch reproducible in clean builds and record its maintenance boundary in verification documentation.

### 2. Restore one continuous terminal surface

The user rejected the initial separate Saved output / Live zsh regions after visual review. Restore saved rows into the fresh SwiftTerm display buffer before shell startup, using structured cell insertion rather than replaying escape bytes. Show one terminal, scroll model, selection and prompt without pane labels or artificial gaps. A saved ls command and its listing appear immediately above the fresh prompt. Historical commands remain output-only data, while newly entered input reaches the fresh PTY.

Snapshot capture records meaningful cell extent, hard/soft wrap boundaries and a continuation boundary. Temporary app-owned zsh hooks emit semantic prompt/output markers without editing user configuration, allowing multiline idle prompts to be replaced in full. Omit unused screen padding during restoration, and replace the idle cursor's prompt row with the fresh prompt rather than showing two idle prompts. Preserve captured blank lines before that boundary. For running work, retain partial result text and continue on the next row. The entire old idle prompt is excluded at its semantic origin; normal user startup output and the fresh prompt are newly generated in the same surface. This is visual continuation, not runtime restoration.

Saved hard row boundaries are retained and wide rows soft-wrap using normal terminal reflow on resize; horizontal history scrolling and fixed-width rows from the initial split prototype are superseded. Bound the installed tail to 2,000 rendered rows even when wrapping expands it. The live terminal retains its existing independent scrollback limit. Selection/copy works naturally within saved output and across the saved/live boundary. Subsequent live clear-screen/alternate-screen behavior follows ordinary terminal semantics.

### 3. Start fresh runtime state without restarting old work

A fixture restoration starts a new interactive zsh using normal startup configuration. Only newly entered input reaches its PTY. Saved text, including command lines, is display data: it cannot launch ping, resume training, restore variables, or recreate jobs. Normal user startup configuration still runs as it does for any new shell.

### 4. Gate persistence integration on the smaller contract

Prove colors, multiline/Unicode text, truncation to the newest 2,000 rows, safe controls, continuous selection/copy, normal reflow, resize, and fresh-shell interaction. Measure capture/restore memory and latency with increasingly large streamed fixtures and verify retained snapshot/display memory remains bounded by the row cap and row content, rather than total historical row count. No historical page loading or virtualization is needed. Record failures before enabling dependent integration.

## Risks / Trade-offs

- [Output older than the retained tail is lost] -> Verify newest-row retention without adding a truncation notice or disclaimer to the UI.
- [A single very wide row can still use substantial memory] -> Include wide-row fixtures and report measurements; a row cap is not an absolute byte ceiling.
- [Snapshot conversion drops colors or mishandles Unicode] -> Compare fixtures containing foreground/background colors, multiline text, and wide/combining characters.
- [Historical controls reach external state] -> Keep saved rendering disconnected from the live parser and observe PTY writes, clipboard access, and external requests in adversarial checks.
- [Restoration accidentally interprets control text] -> Insert sanitized structured cells only, keep parser state fresh, and verify adversarial controls never cause callbacks or PTY writes.

## Migration Plan

Complete and archive the prerequisite before implementation. Reuse its shell startup/lifecycle behavior. This increment introduces a fixture snapshot format and presentation boundary without production data migration; rollback is a local app rebuild. Keep downstream persistence/history integration aligned with this bounded snapshot format. Archive only after the harness and acceptance checks pass.
