# Draft capture and five-minute grace verification

Draft saving extends existing shell, persistence, and dismissal paths. Shell integration uses additive ZLE hooks and a private request FIFO: a save requests the current buffer and cursor using a unique nonce, without injecting terminal input. Ordinary keystrokes report only input state; no draft checkpoint or timer runs per keystroke. Capture includes PREBUFFER at continuation prompts. Missing or stale capture retains the live shell.

Draft text and Unicode cursor position are encoded together in the existing SQLite draft column and committed with the snapshot generation. Storage version 3 retains older archives and rejects unsupported newer versions. A reliably captured nonempty idle draft qualifies for History even without an executed command. Untouched empty sessions and partial output from a first running command remain ineligible. Recovery retains durably committed draft-only items without starting a shell. Reopening assigns editable ZLE input after prompt readiness, without typing Enter or replaying commands; historical installation excludes the old prompt/draft rows.

The deadline uses ContinuousClock elapsed time and one reschedulable dispatch item. A wake notification revalidates elapsed duration and session state. Return, replacement, explicit exit, Keep idle, and active/uncertain state cancel or override retirement. Failed draft saving reuses the existing dismissal error choices. Keep idle does not block an explicit confirmed archive switch. Active-work switching still retains only completed durable state or prior history and excludes interrupted command metadata, partial output, and shutdown bytes.

## Automated coverage

- Shell checks cover multiline/Unicode and bracketed paste, cursor movement, continuation prompts, custom widgets, existing user hooks/configuration, exact restoration without execution, and removed capture integration failing closed.
- Storage checks cover draft-only eligibility, text/cursor/output atomicity under injected write failures, version 1/2 compatibility, restart/recovery, replacement cleanup, and exclusion of unused or partial checkpoints.
- Lifecycle checks use real zsh with an injected clock: 299/300-second boundaries, repeated hiding and return, History browsing, delayed/wake reconciliation, Keep idle, running work, return during capture and shutdown, disk-full preservation, shell-start retry, same-item rearchival, failed capture blocking a switch, and stale deadlines after explicit exit.
- Native `--drafts-only` checks include the reported `ls` -> type `slee` -> switch History -> reopen source sequence, asserting both retained `ls` state and editable `slee` at cursor four without execution. They also cover the real popup and confirmation controls: draft-only timeout, exact multiline restoration with cursor, one displayed copy, cancellation, Keep idle switching, source-draft preservation, and exclusion of partial running work.

## Reproduction

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh --drafts-only
scripts/check-popup.sh --history-only
scripts/check-popup.sh --eligibility-only
openspec validate preserve-drafts-and-grace-period --strict
```

Native checks require desktop access; restricted Launch Services attempts can fail before the app starts. Five-minute boundary and wake tests advance an injected monotonic clock; they do not physically suspend the machine or wait five minutes in real time. Storage failure tests inject failures around the durable commit and do not simulate physical power loss.

## Results (20 October 2026)

The complete automated suite passed: 47 tests, zero failures. Native draft, History, and archive-eligibility suites passed with desktop access, covering actual popup confirmation controls and fresh-shell rendering. Strict OpenSpec validation and whitespace checks passed. All six implementation tasks, including removal of the explicit archive control, are complete. The change was archived on 20 October 2026 after synchronizing all three affected capabilities to the main specs.

Graphify was refreshed with AST-only extraction and no backup output. It continues to report partial extraction of the vendored MetalTerminalRenderer.swift and KittyGraphics.swift files and zero nodes from hooks.json, launch.json, and coverage.json. These graph warnings do not indicate a failed application build.

The reported `ls` / `slee` sequence passed in the native popup. The normal app bundle had still contained the older executable from before draft preservation was implemented; verification builds alone had not repackaged it. The normal bundle was rebuilt for use after relaunch.

The explicit Archive session control and its action were subsequently removed at the user's request. New session remains the explicit save-and-replace action; native History setup now uses that same production action. The release app bundle was rebuilt and signed after the removal.
