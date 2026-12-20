#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${1:-}" == "--universal" ]]; then
    app="build/Universal/AnyTimezone.app"
    slices=()
    for arch in arm64 x86_64; do
        triple="$arch-apple-macosx13.0"
        swift build -c release --triple "$triple" --product AnyTimezone
        bin="$(swift build -c release --triple "$triple" --show-bin-path)"
        slices+=("$bin/AnyTimezone")
    done
else
    app="build/AnyTimezone.app"
    swift build -c release --product AnyTimezone
    bin="$(swift build -c release --show-bin-path)"
fi
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources" build/AppIcon.iconset
swift Scripts/Icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$resources/AppIcon.icns"
plutil -lint Resources/Info.plist
cp Resources/Info.plist "$app/Contents/"
cp Resources/ThirdPartyNotices.txt "$resources/"
cp LICENSE "$resources/LICENSE.txt"
exe="$app/Contents/MacOS/AnyTimezone"
if [[ "${1:-}" == "--universal" ]]; then
    xcrun lipo -create "${slices[@]}" -output "$exe"
    chmod 755 "$exe"
    xcrun lipo "$exe" -verify_arch arm64 x86_64
else
    install -m 755 "$bin/AnyTimezone" "$exe"
fi
# Remove the linker debug map, which includes absolute paths to the build machine.
xcrun strip -S "$exe"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --all-architectures --strict --verbose "$app"
echo "$PWD/$app"
