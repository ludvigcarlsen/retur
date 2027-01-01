#!/usr/bin/env bash
# See every widget (iOS + Android, every size + state) at real relative sizes.
# Renders whichever platforms have a running device/sim, montages each, opens them.
# Usage: tool/show-widgets.sh
set -euo pipefail
cd "$(dirname "$0")/.."

ALL="$(pwd)/build/widget-snapshots-all"
rm -rf "$ALL"; mkdir -p "$ALL"
made=()

if xcrun simctl list devices booted 2>/dev/null | grep -q Booted; then
  echo "== iOS =="
  tool/render-widgets.sh
  # native sizes (-geometry +gap, no WxH) so 2x1 reads wider than 1x1
  montage build/widget-snapshots/*-light.png -geometry +14+14 -background "#e9e9ee" -tile 4x "$ALL/ios-widgets.png"
  made+=("$ALL/ios-widgets.png")
else
  echo "== iOS skipped (no booted simulator) =="
fi

if adb devices 2>/dev/null | grep -q "	device$"; then
  echo "== Android =="
  tool/render-widgets-android.sh
  montage build/widget-snapshots-android/*-light.png -geometry +14+14 -background "#e9e9ee" -tile 6x "$ALL/android-widgets.png"
  made+=("$ALL/android-widgets.png")
else
  echo "== Android skipped (no running emulator/device) =="
fi

[ ${#made[@]} -gt 0 ] || { echo "nothing rendered"; exit 1; }
open "${made[@]}"
echo "opened: ${made[*]}  (dark variants alongside in build/widget-snapshots*/)"
