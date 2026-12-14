#!/usr/bin/env bash
# Builds Switchboard.app into ./build and signs it ad hoc.
# Usage: scripts/build-app.sh            # release build
#        CONFIG=debug scripts/build-app.sh
set -euo pipefail

cd "$(dirname "$0")/.."
config="${CONFIG:-release}"
app="build/Switchboard.app"

swift build -c "$config" --product Switchboard
bin_dir="$(swift build -c "$config" --show-bin-path)"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin_dir/Switchboard" "$app/Contents/MacOS/Switchboard"
cp Support/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >/dev/null
codesign --force --sign - "$app"

echo "Built $(pwd)/$app"
