#!/usr/bin/env bash
# Builds Switchboard.app into ./build and signs it ad hoc.
# Usage: scripts/build-app.sh                # release build for this Mac
#        UNIVERSAL=1 scripts/build-app.sh    # Apple silicon + Intel, for distribution
#        CONFIG=debug scripts/build-app.sh
set -euo pipefail

cd "$(dirname "$0")/.."
config="${CONFIG:-release}"
app="build/Switchboard.app"

arch_flags=()
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
  arch_flags=(--arch arm64 --arch x86_64)
fi

# The ${arr[@]+...} form keeps an empty array safe under `set -u` in macOS's bash 3.2.
swift build -c "$config" --product Switchboard ${arch_flags[@]+"${arch_flags[@]}"}
bin_dir="$(swift build -c "$config" ${arch_flags[@]+"${arch_flags[@]}"} --show-bin-path)"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin_dir/Switchboard" "$app/Contents/MacOS/Switchboard"
cp Support/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist" >/dev/null
codesign --force --sign - "$app"

echo "Built $(pwd)/$app"
