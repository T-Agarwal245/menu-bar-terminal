# Menu Bar Terminal

A native macOS menu bar utility with an interactive zsh terminal that keeps running while hidden.

## Build and run

Requires macOS **13.0 or newer** and an Xcode toolchain supporting **Swift 6.0 or newer**. SwiftTerm is pinned to **1.20.0**; `Package.resolved` records dependency revisions. The first build needs network access to fetch dependencies. This increment was built with Swift 6.4; older supported toolchains and macOS versions have not been runtime tested.

```sh
scripts/build-app.sh
open "build/Menu Bar Terminal.app"
```

The build creates an app bundle under `build/` and signs it ad hoc for local use. It does not install a login item or helper. Use `scripts/build-app.sh debug` for a debug bundle. Build scripts select SwiftPM's native build system because this machine's Xcode build system cannot compile the dependency's optional Metal resources. The terminal uses the default Core Graphics renderer. Only run one copy at a time so copies do not compete for the global shortcut.

Click the terminal icon or press **Control–Option–Space** to open and focus the terminal. Clicking the icon again keeps it open. Click outside or invoke the shortcut again to hide it. **Escape goes to the terminal**, and there is no Close button. Shortcut dismissal returns focus to the previous app; outside clicks retain the clicked app's focus. The app has no Dock icon or ordinary window.

Choose **Change shortcut…**, then press a key with Control, Option, or Command. Escape cancels recording and returns focus to the terminal. A successful change is saved for the next launch. If registration fails, the popup explains the error and the previous working shortcut stays active. If the saved shortcut is occupied at launch, the icon remains usable. Conflicts outside macOS's hotkey registration system may not be discoverable.

Each session runs `/bin/zsh -i` in your home directory, preserving the inherited environment, `.zshenv`, `.zshrc`, aliases, prompts, and `ZDOTDIR`. A temporary startup shim restores your original `ZDOTDIR` before sourcing your `.zshenv`; zsh then loads the remaining interactive startup files itself. This is an interactive, non-login shell. No persistent zsh or kitty configuration changes are required.

Select text and use **Command–C** to copy; use **Command–V** to paste clipboard text, including Unicode and multiple lines. Native Edit menu actions route to the focused terminal and preserve bracketed-paste mode when the foreground program enables it. The terminal follows popup size changes. Hiding detaches the renderer while output continues draining into a buffer capped at 2,000 scrollback rows plus the screen. Full transcript storage comes in a later increment. Reopening returns to the same shell. Exiting the session shell immediately creates a fresh session without changing popup visibility; this does not archive output. Nested-shell exit and zsh's rejection of exit for live jobs keep the current session.

Use **Quit** to stop the app. Shutdown terminates and reaps its shell and signals the known foreground process group. Full descendant ownership, automatic disposal, archives, and durable transcripts are later increments.

## Verification

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --build-system native --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh
```

The second command requires a graphical macOS login session. It packages checks as an accessory app and launches through Launch Services. Checks cover native shortcut registration, popup focus and dismissal, terminal Escape, shortcut-recording cancellation, selection/copy, resize, shell replacement, hidden verbose output, and bounded scrollback. PTY tests exercise startup fixtures, custom and redirected `ZDOTDIR`, aliases, nested/rejected exit, output draining, and repeated shutdown. See [terminal verification](docs/verification/embed-interactive-terminal.md) and the earlier [popup foundation report](docs/verification/create-menu-bar-popup.md).

For a read-only idle sample:

```sh
xcrun clang scripts/measure-idle.c -o .build/measure-idle
.build/measure-idle APP_PID 10 3
```

## Planned increments

See the [implementation roadmap](docs/planning/README.md) and [Kanban board](docs/planning/KANBAN.md). Implement changes in dependency order.
