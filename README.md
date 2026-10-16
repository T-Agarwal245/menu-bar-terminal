# Menu Bar Terminal

A native macOS menu bar utility. This first increment provides the popup and keyboard access; the terminal itself is a later change.

## Build and run

Requires macOS **13.0 or newer** and an Xcode toolchain supporting **Swift 6.0 or newer**. There are no external package dependencies. The deployment target is 13.0 in both Package.swift and Info.plist; the current validation machine is described in the verification report. Older macOS versions have not been runtime tested.

```sh
scripts/build-app.sh
open "build/Menu Bar Terminal.app"
```

The build creates an app bundle under `build/` and signs it ad hoc for local use. It does not install a login item or helper. The local bundle omits debug symbols. Use `scripts/build-app.sh debug` for a debug bundle. For a clean build, run `swift package clean` before the build script. Only run one copy at a time so the two copies do not compete for the global shortcut.

Click the terminal icon in the menu bar, or press **Control–Option–Space**. Click outside, press Escape, use Close, or invoke the shortcut again to dismiss. The app has no Dock icon or ordinary window. Close and shortcut dismissal return focus to the app that was active before opening; outside clicks retain the clicked app's focus.

Choose **Change shortcut…**, then press a key with Control, Option, or Command. Escape cancels recording. A successful change is saved for the next launch. If registration fails, an error appears in the popup and the previous working shortcut stays active. If the saved shortcut is occupied at launch, the icon remains usable so you can choose another. A shortcut intercepted outside the macOS hotkey registration system may not be discoverable as a registration conflict.

Use **Quit** in the popup to stop the app. This build displays a placeholder and launches no shell.

## Verification

```sh
swift test --disable-sandbox --cache-path .build/cache --config-path .build/config --security-path .build/security --manifest-cache local
scripts/check-popup.sh
```

The second command needs a graphical macOS login session. It packages the checks as an accessory app and launches them through macOS Launch Services, matching the app-bundle launch path. It tests actual native shortcut registration/conflicts, popup focus across repeated cycles, and preference reuse. Unit tests cover preference persistence, invalid saved input, and preservation of the previous shortcut after failure. Native checks also cover the status-button action, the app’s Carbon hotkey handler, app-deactivation dismissal, focus return, and a separate-process preference read. See the verification report for limits of direct global-keystroke and pointer-click automation.

For a read-only idle sample, identify the running app PID, then:

```sh
xcrun clang scripts/measure-idle.c -o .build/measure-idle
.build/measure-idle APP_PID 10 3
```

This reports CPU as a percentage of one core, resident memory, interrupt wakeups, and package idle wakeups in three ten-second windows. Some restricted environments require permission to inspect even a locally built process. See [recorded validation](docs/verification/create-menu-bar-popup.md) for measured results and limitations.

## Planned increments

See the [implementation roadmap](docs/planning/README.md) and [Kanban board](KANBAN.md). Implement changes in dependency order; this repository's planning material describes later behavior that this first build does not provide yet.
