#!/usr/bin/env bash
# See every widget (iOS + Android, all states) as one montage, opened on screen.
# Renders whichever platforms have a running device/sim.
# Usage: tool/show-widgets.sh
set -euo pipefail
cd "$(dirname "$0")/.."

ALL="$(pwd)/build/widget-snapshots-all"
rm -rf "$ALL"; mkdir -p "$ALL"

if xcrun simctl list devices booted 2>/dev/null | grep -q Booted; then
  echo "== iOS =="
  tool/render-widgets.sh && for f in build/widget-snapshots/*.png; do cp "$f" "$ALL/ios-$(basename "$f")"; done
else
  echo "== iOS skipped (no booted simulator) =="
fi

if adb devices 2>/dev/null | grep -q "	device$"; then
  echo "== Android =="
  tool/render-widgets-android.sh && for f in build/widget-snapshots-android/*.png; do cp "$f" "$ALL/android-$(basename "$f")"; done
else
  echo "== Android skipped (no running emulator/device) =="
fi

shopt -s nullglob
light=("$ALL"/*-light.png)
[ ${#light[@]} -gt 0 ] || { echo "nothing rendered"; exit 1; }

montage "${light[@]}" -tile 3x -geometry 420x+12+12 -background "#e9e9ee" "$ALL/all-widgets.png"
open "$ALL/all-widgets.png"
echo "opened $ALL/all-widgets.png (${#light[@]} tiles, light mode; dark variants alongside)"
