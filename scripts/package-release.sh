#!/usr/bin/env bash
# Builds a universal Switchboard.app and zips it for a GitHub release.
# Usage: scripts/package-release.sh   # writes build/Switchboard-<version>.zip and prints its SHA-256
set -euo pipefail

cd "$(dirname "$0")/.."
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Support/Info.plist)"
zip="build/Switchboard-${version}.zip"

UNIVERSAL=1 scripts/build-app.sh
codesign --verify --strict build/Switchboard.app

rm -f "$zip"
# ditto keeps the bundle's code signature and metadata intact, unlike plain zip.
ditto -c -k --keepParent build/Switchboard.app "$zip"

echo "Packaged $(pwd)/$zip"
shasum -a 256 "$zip"
