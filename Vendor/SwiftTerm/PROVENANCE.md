# SwiftTerm local library build

Upstream: https://github.com/migueldeicaza/SwiftTerm
Version: 1.20.0
Revision: 5d14406844143538cd8f8851d2d8a67c1fe443e5
License: MIT (LICENSE)

Sources/SwiftTerm is copied from that revision. Package.swift selects only the macOS library and its Metal resource; shader source is copied for the upstream runtime-compilation fallback, avoiding a separate Metal compiler installation. Upstream tools/tests and their dependencies are omitted.

Library additions:
- RenderedSnapshotAccess.swift exposes capture row/cursor information, native resolved colors and bounded direct cell installation without escape parsing.
- SwiftTermBuildInfo.swift replaces the upstream build-info plugin's generated file with fixed provenance for this pinned modified distribution. No build-tool plugin or host Git lookup is needed, and the application's Git revision cannot be mistaken for SwiftTerm's.

Local upstream-file patches:
- CharData.swift adds a display-only snapshotRGB color with resolved 16-bit channels.
- Apple/AppleTerminalView.swift maps that color directly without consulting the fresh palette.
- KittyPlaceholder.swift excludes snapshot colors from image-placeholder interpretation.
- Mac/MacCaretView.swift bounds the caret blink to 10 seconds after the last cursor activity (focus, typing or output), then rests visible; Apple/AppleTerminalView.swift restarts it from updateCursorPosition. An idle popup no longer makes the window server composite every frame.

The escape parser never creates snapshotRGB. These patches let one terminal buffer preserve saved colors exactly while accepting fresh shell output normally. Rebase these patches/additions and rerun transcript fixtures when upgrading.
