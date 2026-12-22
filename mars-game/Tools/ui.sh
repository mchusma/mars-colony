#!/bin/bash
# Draws the real interface over the real scene on this Mac, offscreen, without building the app.
# Usage: Tools/ui.sh Tools/screens.swift outdir [names]
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d)
cp Colony/mars.jpg "$W/"
{ echo 'import AppKit'; echo 'import Metal'
  cat Colony/Engine/*.swift EngineTests/bot.swift Colony/Art/*.swift Colony/CityScene.swift Colony/Sound.swift Colony/Game.swift Colony/UI/*.swift "$1"; } > "$W/main.swift"
shift
MARS_MAP="$W/mars.jpg" nice -n 15 swift -O "$W/main.swift" "$@" 2>&1 | grep -E 'error|FAIL|^[a-z]+ [0-9]|reason:'
