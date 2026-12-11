#!/bin/bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_dir"
configuration="${1:-release}"
if [[ "$configuration" != release && "$configuration" != debug ]]; then
    echo "Usage: $0 [release|debug]" >&2
    exit 2
fi
export CLANG_MODULE_CACHE_PATH="$project_dir/.build/module-cache"
swift build --disable-sandbox --cache-path "$project_dir/.build/cache" --config-path "$project_dir/.build/config" --security-path "$project_dir/.build/security" --manifest-cache local -debug-info-format none --configuration "$configuration" --product MenuBarTerminal
binary_dir="$(swift build --disable-sandbox --cache-path "$project_dir/.build/cache" --config-path "$project_dir/.build/config" --security-path "$project_dir/.build/security" --manifest-cache local -debug-info-format none --configuration "$configuration" --show-bin-path)"
bundle="$project_dir/build/Menu Bar Terminal.app"
mkdir -p "$bundle/Contents/MacOS"
mkdir -p "$bundle/Contents/Resources"
cp -Rf "$binary_dir/SwiftTerm_SwiftTerm.bundle" "$bundle/Contents/Resources/"
cp "$binary_dir/MenuBarTerminal" "$bundle/Contents/MacOS/MenuBarTerminal"
cp Resources/Info.plist "$bundle/Contents/Info.plist"
cp Resources/AppIcon.icns "$bundle/Contents/Resources/AppIcon.icns"
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
echo "$bundle"
