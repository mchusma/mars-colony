#!/bin/bash
# Draws the real scene code to a PNG on this Mac, at low priority, without building the app.
# Usage: Tools/preview.sh Tools/sheet.swift out.png [args]
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d)
{ echo 'import AppKit'; echo 'import Metal'; cat Colony/Engine/*.swift EngineTests/bot.swift Colony/Art/*.swift Colony/CityScene.swift "$1"; } > "$W/main.swift"
shift
nice -n 15 swift -O "$W/main.swift" "$@" 2>&1 | grep -E 'error:|FAIL|^[a-z]+ [0-9]'
