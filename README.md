# Menu Bar Terminal

A native macOS menu bar app that gives you a zsh terminal one keystroke away. Press **Control–Option–Space**, run a command, click away. The shell keeps running while hidden, and finished sessions are saved to a searchable history.

## Features

- **Always one shortcut away.** Opens from the menu bar icon or a global shortcut you can change. No Dock icon, no window to manage.
- **Your real shell.** Runs `/bin/zsh -i` with your own `.zshenv`, `.zshrc`, aliases and prompt. Nothing in your configuration is changed.
- **Keeps working while hidden.** Commands keep running when the popup is closed. The menu bar icon shows when work is running, finished, or failed.
- **Automatic history.** Every finished command saves the newest 2,000 rows of colored output, with its directory and exit status. Idle sessions are archived when you dismiss the popup.
- **Search and reopen.** Search past output and commands, with typo and prefix matching. Reopen a session to pick up in the same directory with its output above a fresh prompt.
- **Star, keep idle, export.** Star sessions to keep them forever (others expire after 7 days). Keep idle holds a shell open while hidden. Copy or export any session's output as text.
- **Light on resources.** Event-driven, no polling. Effectively zero CPU while idle, and retired sessions give their memory back.

## Install

1. Download `Menu-Bar-Terminal-<version>.dmg` from the [Releases](../../releases) page.
2. Open it and drag **Menu Bar Terminal** into **Applications**.
3. The app is not notarized, so the first time, right-click it in Applications and choose **Open**, then **Open** again.

Requires macOS 13 or newer.

## Usage

| Action | How |
|---|---|
| Open or hide the terminal | **Control–Option–Space**, or click the menu bar icon |
| Change the shortcut | Click the shortcut button in the popup's status bar, then press a new combination |
| Start a fresh shell | **New session** |
| Browse saved sessions | **History** (search at the top; **Details** to inspect, **Reopen** to continue) |
| Continue the latest archive | **Reopen last** |
| Copy or export output | **More…** → **Copy all output** / **Export text…** |
| Open automatically at login | **More…** → **Open at Login** |
| Quit | **Quit** in the popup, or **Command–Q** |

Saved sessions live in `~/Library/Application Support/MenuBarTerminal/`, readable only by you. Nothing leaves your Mac.

The full behavior reference, covering when sessions are archived, drafts, retention, deletion recovery and failure handling, is in [docs/behavior.md](docs/behavior.md).

## Build from source

Requires Xcode with Swift 6.0 or newer. All dependencies are in the repository, so no download is needed.

```sh
scripts/build-app.sh          # builds build/Menu Bar Terminal.app (release, ad hoc signed)
open "build/Menu Bar Terminal.app"
scripts/make-dmg.sh           # builds dist/Menu-Bar-Terminal-<version>.dmg
```

Run only one copy at a time, so two copies don't compete for the global shortcut.

## Tests

```sh
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox \
  --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh        # native popup checks; needs a logged-in graphical session
```

`check-popup.sh` also takes focused modes such as `--transcript-only`, `--history-only`, `--search-only` and `--persistence-only`. See [docs/behavior.md](docs/behavior.md#verification) for the full list.

## Project layout

| Path | Contents |
|---|---|
| `Sources/MenuBarTerminal` | App entry point |
| `Sources/PopupUI` | Popup, menu bar item, terminal adapter, history UI |
| `Sources/TerminalCore` | PTY sessions, shell activity tracking, SQLite storage and search |
| `Sources/PTYSupport` | Small C helpers for the pseudo-terminal |
| `Sources/PopupChecks` | Native integration checks run as an app bundle |
| `Vendor/SwiftTerm` | Vendored [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) 1.20.0 with local patches ([provenance](Vendor/SwiftTerm/PROVENANCE.md)) |
| `docs/`, `openspec/` | Behavior reference, verification reports and change specs |

## Acknowledgments

Terminal emulation by [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) by Miguel de Icaza, MIT License.

## License

[MIT](LICENSE) © 2026 Tanmay Agarwal. You can use, modify and redistribute this code, including commercially, as long as the copyright notice and license are kept. The vendored SwiftTerm keeps its own [MIT license](Vendor/SwiftTerm/LICENSE).
