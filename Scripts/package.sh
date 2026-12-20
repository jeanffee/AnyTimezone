#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

tools=.build/dmg-tools
if [[ ! -x "$tools/bin/dmgbuild" ]]; then
    python3 -m venv "$tools"
    "$tools/bin/python" -m pip install --only-binary=:all: dmgbuild==2.0.0
fi
./Scripts/build.sh --universal
swift Scripts/InstallerBackground.swift build/Universal
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
name="AnyTimezone-$version-universal.dmg"
stage="$(mktemp -d "$PWD/build/Universal/package.XXXXXX")"
trap 'rmdir "$stage" 2>/dev/null || true' EXIT
"$tools/bin/dmgbuild" -s Scripts/dmg-settings.py "AnyTimezone" "$stage/$name"
hdiutil verify "$stage/$name"
mv "$stage/$name" "build/$name"
(cd build && shasum -a 256 "$name" > "$name.sha256")
echo "$PWD/build/$name"
