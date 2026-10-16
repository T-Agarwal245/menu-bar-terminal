# Interactive terminal verification

Verified on 16 October 2026 with macOS 27.0.1 (26A434), Apple Silicon, and Apple Swift 6.4. SwiftTerm is pinned to 1.20.0 at revision `5d14406844143538cd8f8851d2d8a67c1fe443e5`; dependency revisions are recorded in `Package.resolved`.

## Automated checks

Run:

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --build-system native --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh
scripts/build-app.sh
```

The unit/PTY suite passed **5 tests with zero failures**. The native accessory-app integration suite passed all checks through Launch Services in the graphical login session. Local log files are `.build/terminal-tests.log`, `.build/terminal-popup.log`, and `.build/terminal-release.log`.

| Area | Verified behavior |
| --- | --- |
| Input and output | Real interactive `/bin/zsh -i` accepts commands and exposes the fixture's alias and prompt. |
| Startup configuration | Unset `ZDOTDIR` uses the fixture home; inherited `ZDOTDIR` with spaces loads its `.zshenv`; a change to `ZDOTDIR` inside that file controls the later `.zshrc`. Fixture contents remain identical. Fingerprints of existing user `.zshenv`, `.zprofile`, `.zshrc`, `.zlogin`, and kitty configuration also remain unchanged. |
| Resize | PTY `stty size` reflects initial 88×29 and updated 101×35 dimensions; popup resizing increases terminal columns. |
| Access and focus | Immediate launch-time activation, icon opening, repeated opening, configurable native hotkey, preference reuse, and initial terminal focus pass. Clicking an already-open icon leaves it open. No Close button exists. |
| Escape | A real foreground raw-mode program receives byte 27 from the terminal's Escape handling. The popup stays open. Escape during shortcut recording cancels it and restores terminal focus. |
| Clipboard paste | The regression first failed at native Command–V dispatch before the fix. Installing the native app/Edit menu routes Command–V and Paste through the responder chain. A foreground raw-mode program captures clipboard bytes to a temporary file: Unicode, multiline text, plain paste, and bracketed-paste framing match exactly. Checks also cover empty/non-text clipboards, retained focus/visibility, reopening, and shell replacement. Logs: `.build/paste-before.log` and `.build/paste-after.log`. |
| Selection and copy | SwiftTerm selection and copy place rendered terminal text on the pasteboard. |
| Dismissal | The shortcut closes the popup. Deactivation alone keeps it open. Posting an outside-window mouse event through the native event loop exercises the local outside-click monitor and closes it. |
| Hidden output | A command producing 30,000 numbered lines reaches its completion marker while hidden. The view has no window, no output batches use the rendering path, and retained text stays within 2,000 scrollback rows plus the screen. Reopening preserves the PID, identity, and final output. |
| Shell exit | Nested-shell exit and zsh's rejection of exit with running jobs preserve the app-owned shell. Actual shell exit drains final output and reaps the old shell. The popup immediately receives a fresh identity, prompt, and keyboard focus. |
| Shutdown | Four repeated real sessions terminate and reap their directly owned shells, and the known foreground sleep process terminates. App shutdown suppresses replacement. Pending popup presentation is canceled. |

The native runner can pause for 30 seconds with `scripts/check-popup.sh --pause-for-visual-check`. This is an optional verification-only mode.

## Implementation notes and limits

The session owner lives outside the popup view. Read and write readiness use dispatch sources without periodic polling. Each source owns a duplicate descriptor and closes it in its cancellation handler, preventing descriptor reuse races during immediate session replacement. Hidden output feeds the bounded parser without renderer callbacks; showing the popup reattaches its view.

Build scripts select SwiftPM's native build system because the installed Xcode build system failed to compile SwiftTerm's optional Metal shaders. The app uses SwiftTerm's default Core Graphics renderer; resource files are copied into the signed app's Resources directory. SwiftPM 6.4 reports that native build mode is deprecated, so future toolchains may require revisiting this build setting.

Native checks dispatch local AppKit key and mouse events and exercise the Carbon hotkey handler directly. They do not claim physical global-keystroke or pointer automation, nor visual pixel inspection: the computer-use tool timed out when selecting the accessory app. The global outside-click monitor is installed alongside the verified local monitor, but clicks into other applications were not independently automated in this run. Older supported macOS/toolchain combinations were not runtime tested.

Shutdown covers the directly owned shell and the known foreground group. Full descendant ownership, durable transcripts, archival, automatic disposal, and session recovery remain scoped to later changes in the roadmap. This increment does not claim that ended-session output is archived.
