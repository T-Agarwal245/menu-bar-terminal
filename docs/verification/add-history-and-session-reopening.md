# History and session reopening

The history change adds explicit idle archival, metadata-only browsing, Back, and Reopen last. History is sorted by archive time without pagination and excludes the current logical session. Browsing detaches the renderer while preserving its shell, output, and draft. Popup dimensions remain unchanged.

Both activation routes load and decode the selected snapshot before changing the source. The inline warning explains completed-state preservation, draft disposal, and detached work. A first-command warning explicitly says that nothing will be archived. Cancellation returns to the terminal. Approval rechecks shell identity, activity, command, and completion count; changed activity requires a fresh decision. Input freezes during the durable save and teardown. Pending completion output and storage writes resolve before archiving. Interrupted-task metadata, partial output, and shutdown bytes are excluded. A save failure leaves the source live.

Restoration installs colored cells through the existing output-only API, then starts one fresh shell after the source has finished shutting down. Reopened commands save under the original logical ID. The existing atomic SQLite/file transaction replaces the snapshot, removes the superseded file after commit, and retries interrupted cleanup on storage initialization. Existing star/deadline columns are preserved by replacement; starring and expiry policy are supplied by later increments. Rearchiving without a new command preserves the prior snapshot/title/result and updates archive time.

Missing directories fall back to home with a notice. Shell launch errors are shown outside the transcript and have a Retry shell action. Retry starts the same owner without installing another copy of the historical cells or adding an archive.

## Reproducible checks

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh --history-only --capture-history
scripts/check-popup.sh --eligibility-only
scripts/check-popup.sh --persistence-only
scripts/check-popup.sh --transcript-only
scripts/check-popup.sh
```

Native checks require desktop access. Optional captures are written to `/private/tmp/history-list.png`, `/private/tmp/history-terminal.png`, and `/private/tmp/history-confirmation.png`.

The focused history suite exercises empty history, manual archival, ordering, same-size navigation, draft cancellation, saved-directory startup, retained output, no historical execution, rearchival without commands, Reopen last during running work, failed target loads, failed source archives, last-completed-state preservation, combined 2,000-row replacement, first-command confirmation/cancellation with no source archive, launch retry, missing-directory fallback, long-title hover, and corrupt/unsupported targets through Reopen last. Storage unit checks additionally cover metadata browsing despite a missing unrelated snapshot, selected-file loading, immediate old-file cleanup, atomic replacement failures, and interrupted cleanup recovery. Existing transcript checks cover colored cells, shared selection/scrolling, wrapping, and safe historical rendering.

## Results

Verified on 19 October 2026: 22 unit tests passed with no failures; the focused History, persistence, transcript continuation, and full native popup suites passed. History/terminal/confirmation captures were inspected. A regression caused by long archive titles increasing the popup's minimum width was fixed and covered by an explicit same-size check. The native suite also verifies fresh activity and identity checks before accepting a pending confirmation, and startup failure after the source archive has committed. Strict OpenSpec validation passed.

## Shared archive eligibility follow-up

All retirement paths require completed-command state or useful retained history before archiving. Empty idle prompts and unfinished first commands are discarded, including when partial output exists. New session now uses the same preservation-before-shutdown path as History activation; it never captures interrupted work or shutdown output into an eligible source's archive. Reopened history remains eligible even before another command completes. Completion of a command such as `true` qualifies despite producing no printed output.

Storage schema version 2 adds explicit eligibility. The additive migration retains completed-command records and older retained command/text evidence; recovery removes unused checkpoints independently of their archival flag and cleans up their files. Eligible archives with missing titles remain preserved. New ineligible checkpoints are rejected before queuing or allocating snapshot files. Required disposal failures retain the live source for retry, and saves already in flight resolve before disposal.

`--eligibility-only` compares complete durable records and snapshot file sets for repeated empty New session, manual archival, shell exit, idle hiding, quit and storage restart. It also tests first-command partial output through New session, History and Reopen last; visible warnings; cancellation; disposal failure/retry; retention of prior completed work and reopened history; and completed commands without printed output. Storage tests cover migration from version 1, recovery after archival flag changes, atomic disposal failure, legitimate empty-title retained work, and prevention of queued/retried empty checkpoints. The older regression that expected a blank idle checkpoint and the older New session post-shutdown save-failure fixture have been replaced with assertions for the revised contract.

Follow-up verification on 19 October 2026: all 25 unit tests and the native eligibility, History, persistence, and full popup suites passed. The eligibility suite confirms that repeated empty replacements and first-command interruptions leave the entire archive list and snapshot file set unchanged, including after recovery.
