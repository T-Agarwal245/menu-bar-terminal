#!/bin/bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_dir"
export CLANG_MODULE_CACHE_PATH="$project_dir/.build/module-cache"
swift_options=(--disable-sandbox --cache-path "$project_dir/.build/cache" --config-path "$project_dir/.build/config" --security-path "$project_dir/.build/security" --manifest-cache local)
swift build "${swift_options[@]}" --product PopupChecks
binary_dir="$(swift build "${swift_options[@]}" --show-bin-path)"
bundle="$project_dir/build/PopupChecks.app"
mkdir -p "$bundle/Contents/MacOS"
mkdir -p "$bundle/Contents/Resources"
cp -Rf "$binary_dir/SwiftTerm_SwiftTerm.bundle" "$bundle/Contents/Resources/"
cp "$binary_dir/PopupChecks" "$bundle/Contents/MacOS/PopupChecks"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.menubarterminal.popupchecks</string>
<key>CFBundleName</key><string>PopupChecks</string>
<key>CFBundleExecutable</key><string>PopupChecks</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$bundle"
stdout_file="$(mktemp -t menu-bar-popup-stdout)"
stderr_file="$(mktemp -t menu-bar-popup-stderr)"
: > "$stdout_file"
: > "$stderr_file"
# Launch as a real accessory bundle, not as a foreground command-line process.
launch_status=0
open -n -W --stdout "$stdout_file" --stderr "$stderr_file" "$bundle" --args "$@" || launch_status=$?
cp "$stdout_file" "$project_dir/.build/popup-checks.stdout"
cp "$stderr_file" "$project_dir/.build/popup-checks.stderr"
cat "$stdout_file"
cat "$stderr_file" >&2
if [ "$launch_status" -ne 0 ] || ! /usr/bin/grep -q '^PASS: Native popup integration checks complete$' "$stdout_file"; then
    echo "Native app-bundle checks failed; inspect .build/popup-checks.stderr." >&2
    exit 1
fi
