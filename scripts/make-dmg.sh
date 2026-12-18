#!/bin/bash
# Builds the universal release app and packages it as a drag-to-Applications disk image in dist/.
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_dir"
app="$(UNIVERSAL="${UNIVERSAL:-1}" "$project_dir/scripts/build-app.sh" release | tail -1)"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null || echo 0.0.0)"
mkdir -p dist
staging="$(mktemp -d -t menu-bar-terminal-dmg)"
trap 'rm -rf "$staging"' EXIT
cp -R "$app" "$staging/"
ln -s /Applications "$staging/Applications"
dmg="$project_dir/dist/Menu-Bar-Terminal-$version.dmg"
rm -f "$dmg"
hdiutil create -volname "Menu Bar Terminal" -srcfolder "$staging" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$dmg" >/dev/null
hdiutil verify "$dmg" >/dev/null
echo "$dmg"
