# Idle session lifecycle verification

The lifecycle checks in `IdleLifecycleTests` exercise real zsh sessions and durable storage:

- Safely idle used sessions archive before shell retirement; the next opening starts fresh.
- Blank shells retire without an archive, and Keep idle retains the current shell.
- Draft input remains live; clearing the draft restores safe dismissal.
- Reopening while saving cancels retirement and preserves the same process.
- Hidden failure completion saves automatically, remains unread and live, and is acknowledged only when the terminal opens.
- Save failure retains the hidden session; Cancel enables Keep idle. Failed stable fallback retains the shell again; Discard preserves its durable checkpoint for recovery.
- A failed first save can be discarded without creating an archive.
- Explicit session-shell exit archives and replaces even with Keep idle enabled.
- Archive activation after retirement does not create a duplicate source archive.

The native History checks additionally cover draft-switch confirmation and cancellation, active-work source preservation, failed source saves, archive reopening, and blank-shell retirement followed by reopening. The menu bar combines running or completion symbols with a Keep idle marker; the popup includes text status and working directory.

Commands:

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh --history-only
openspec validate automate-idle-session-lifecycle --strict
```

Draft capture, cursor restoration, and five-minute expiry are intentionally left to `preserve-drafts-and-grace-period`. Current drafts have no destructive timeout. Discarding newer unsaved content preserves an existing stable checkpoint for startup recovery; it does not require failed storage writes to succeed.

Validation result: all 33 automated tests passed, the native History integration checks passed, and strict OpenSpec validation passed. Graphify was refreshed; it reported partial extraction of two vendored SwiftTerm files and no nodes from three configuration files.
