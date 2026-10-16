# Popup foundation verification

Date: 16 October 2026. Change: `create-menu-bar-popup`.

## Build and compatibility

- Machine: Apple silicon (`arm64`), macOS 27.0.1 (26A434).
- Toolchain: Xcode 27.1 (27A9275), Apple Swift 6.4.
- Selected minimum macOS: **13.0**, specified in Package.swift and the bundle Info.plist. Compilation targets macOS 13; runtime compatibility was checked on this Mac, not on older macOS installations.
- Swift package: testable `TerminalCore`, native `PopupUI`, the `MenuBarTerminal` executable, and a native `PopupChecks` verification executable. No external dependencies.
- Build: `scripts/build-app.sh release`; output: `build/Menu Bar Terminal.app`. The script checks ad hoc signing. Local builds omit debug symbols, avoiding a restricted-environment failure in the toolchain's separate symbol generator.
- Bundle declares `LSUIElement = true` and uses accessory activation policy. The app creates a status item and a transient popover, with no main window, terminal process, login item, or helper.

## Automated verification

Three unit tests pass:

1. A changed shortcut survives creating a fresh preferences/coordinator instance.
2. A failed replacement preserves the previous native binding and stored preference.
3. Invalid/corrupt shortcut data cannot turn ordinary typing or Shift-only input into a global binding.

Native integration checks pass in a graphical login session:

- Real Carbon registration succeeds; a competing registration causes an error surfaced through the popup's error label, preserving the prior shortcut. A successful replacement clears the error.
- Dispatching the application's native Carbon hotkey event opens and toggles the popup closed. This exercises its event handler; it does not synthesize a physical keyboard event.
- The status item's actual button action opens the popup, the popup becomes key, and its initial accessible button receives focus. Five consecutive opening/closing cycles pass.
- Deactivating the app dismisses its transient popup. No visible ordinary application window remains. Outside click handling uses [AppKit's transient-popover behavior](https://developer.apple.com/documentation/appkit/nspopover/behavior-swift.enum/transient).
- Reopening from another foreground app and closing explicitly restores that app's focus.
- A separate process reads the saved preference successfully; a recreated app controller registers that saved shortcut.

The integration harness runs a normal AppKit event loop. Its first activation is requested immediately after startup, without waiting for the system menu bar to lay out its anchor. Presentation is checked 300 ms later. This test reproduced the ignored-first-click bug before the fix and passes after it.

Startup investigation: real packaged-app diagnostics showed the process entering UI setup about 67 ms after entering main, and menu-bar clicks arriving while its anchor was visible and attached to a screen. Every failed request remained `active=false` and timed out. The earlier requirement that the app become active before presenting its only popup prevented opening in this launch context.

Corrected sequence: keep the user's presentation request until the system-owned status-item anchor is ready, show the popup, and then request application activation and keyboard focus. App activation is no longer a prerequisite for presenting the popup. Confirm that `isShown` is true before clearing the request. Repeated input while pending does not cancel opening. Readiness retries apply only to the current request and stop after at most one second; closing or quitting cancels them. No idle polling is introduced. Regression cases also cover repeated startup input and shutdown before presentation.

The complete integration suite also passes through `scripts/check-popup.sh`, which packages the checks with `LSUIElement=true` and launches them using `open`, rather than relying only on a foreground command-line host. The user confirmed that the corrected production bundle opens promptly when its menu-bar icon is clicked. Focused local lifecycle logs are available under subsystem `local.menubarterminal.app`, category `Lifecycle`; they contain state flags and no terminal content.

## Direct UI inspection and limits

A direct accessibility inspection of the packaged app showed the terminal placeholder, current shortcut, Change shortcut, Close, and Quit controls; Close was the focused element. The placeholder explicitly says the terminal is coming next.

The computer-use tool repeatedly timed out when asked to inspect this accessory app without a visible popup, and targeted key delivery to another app did not reliably reproduce global activation. Consequently, repeatable acceptance evidence comes from the native integration checks above. Physical shortcut delivery and an actual outside pointer click were not independently verified by the automation tool. The handler, registration/conflict, status-button action, focus, and app-deactivation behavior were verified separately. No additional accessibility or input-monitoring permission is requested by the app.

## Empty-app idle baseline

Measured the release app with its popup hidden, no shell, and no terminal renderer. The read-only sampler uses `proc_pid_rusage` over three consecutive ten-second windows. CPU is a percentage of one core; memory is resident size, not total system pressure. Counters cover the whole app process, including AppKit.

| Window | Seconds | CPU % | Resident MiB | Interrupt wakeups/s | Package idle wakeups/s |
| --- | --- | --- | --- | --- | --- |
| 1 | 10.005 | 0.0057 | 39.938 | 1.0995 | 0.0000 |
| 2 | 10.000 | 0.0005 | 39.938 | 0.2000 | 0.0000 |
| 3 | 10.005 | 0.0025 | 40.156 | 0.7996 | 0.0000 |

These samples were recorded before the startup-readiness fix; resource profiling was not repeated for that fix. This is a short baseline on one machine, not a universal resource guarantee or an agreed numeric budget. The app adds no repeating polling timer. The later terminal and retention increments need their own measurements.

## Reproduce

Follow the root README for build/run and unit/native checks. For measurements, compile `scripts/measure-idle.c` and pass the current app PID. Native UI checks and resource inspection must run outside a restricted environment that blocks WindowServer or process counters. Test preferences use a separate UUID-named domain; successful runs remove that domain.

Implementation is limited to the popup foundation. Terminal behavior, history, retention, and the other planned increments have not been implemented or marked complete.

## Re-verification after startup fixes

Re-ran on 16 October 2026 after the activation-order changes:

- Shell syntax checks passed for both build and verification scripts.
- All three unit tests passed with zero failures.
- The complete native integration suite passed when packaged and launched as an accessory app through Launch Services, including immediate opening, repeated input, focus, shortcuts, persistence, and shutdown cancellation.
- The release app built successfully and its strict signature check passed.
- Compared every file hash and modification time in PopupChecks.app before and after running the normal release build: no test-app file changed.
- Confirmed the production bundle contains only the MenuBarTerminal executable under Contents/MacOS and contains no PopupChecks artifact.
- Strict OpenSpec validation passed for create-menu-bar-popup.

No implementation changes were made during this verification. The direct-input and resource-measurement limitations documented above still apply.
