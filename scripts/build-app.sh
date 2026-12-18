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
swift_build() {
    swift build --disable-sandbox --cache-path "$project_dir/.build/cache" --config-path "$project_dir/.build/config" --security-path "$project_dir/.build/security" --manifest-cache local -debug-info-format none --configuration "$configuration" "$@"
}
bundle="$project_dir/build/Menu Bar Terminal.app"
mkdir -p "$bundle/Contents/MacOS"
mkdir -p "$bundle/Contents/Resources"
# UNIVERSAL=1 builds Apple Silicon and Intel slices and joins them, so one
# download runs on every supported Mac. make-dmg.sh and releases use it.
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
    # Each slice is copied out at once: some SwiftPM versions put every
    # architecture's build in the same products folder.
    slice_dir="$project_dir/.build/universal-slices"
    rm -rf "$slice_dir"
    mkdir -p "$slice_dir"
    slices=()
    for arch in arm64 x86_64; do
        swift_build --arch "$arch" --product MenuBarTerminal
        arch_dir="$(swift_build --arch "$arch" --show-bin-path)"
        cp "$arch_dir/MenuBarTerminal" "$slice_dir/MenuBarTerminal-$arch"
        slices+=("$slice_dir/MenuBarTerminal-$arch")
    done
    binary_dir="$arch_dir"
    lipo -create "${slices[@]}" -output "$bundle/Contents/MacOS/MenuBarTerminal"
else
    swift_build --product MenuBarTerminal
    binary_dir="$(swift_build --show-bin-path)"
    cp "$binary_dir/MenuBarTerminal" "$bundle/Contents/MacOS/MenuBarTerminal"
fi
cp -Rf "$binary_dir/SwiftTerm_SwiftTerm.bundle" "$bundle/Contents/Resources/"
cp Resources/Info.plist "$bundle/Contents/Info.plist"

# Sparkle ships as a prebuilt framework; it must sit in Contents/Frameworks.
sparkle="$binary_dir/Sparkle.framework"
if [[ ! -d "$sparkle" ]]; then
    sparkle="$(find "$project_dir/.build/artifacts" -path '*macos*/Sparkle.framework' -maxdepth 6 -type d | head -1)"
fi
if [[ -z "$sparkle" || ! -d "$sparkle" ]]; then
    echo "Sparkle.framework was not found in the build output" >&2
    exit 1
fi
mkdir -p "$bundle/Contents/Frameworks"
rm -rf "$bundle/Contents/Frameworks/Sparkle.framework"
ditto "$sparkle" "$bundle/Contents/Frameworks/Sparkle.framework"
if ! otool -l "$bundle/Contents/MacOS/MenuBarTerminal" | grep -q "@executable_path/../Frameworks"; then
    install_name_tool -add_rpath "@executable_path/../Frameworks" "$bundle/Contents/MacOS/MenuBarTerminal"
fi

# Optional release settings. MARKETING_VERSION sets both version keys, since
# Sparkle compares CFBundleVersion. SPARKLE_PUBLIC_KEY turns on update checks.
plist="$bundle/Contents/Info.plist"
if [[ -n "${MARKETING_VERSION:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $MARKETING_VERSION" "$plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $MARKETING_VERSION" "$plist"
fi
if [[ -n "${SPARKLE_PUBLIC_KEY:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Delete :SUPublicEDKey" "$plist" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :SUPublicEDKey string $SPARKLE_PUBLIC_KEY" "$plist"
fi
cp Resources/AppIcon.icns "$bundle/Contents/Resources/AppIcon.icns"
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
echo "$bundle"
