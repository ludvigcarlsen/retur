#!/usr/bin/env bash
# Render every Android (Glance) widget state to PNG, headless, via an instrumented test.
# Usage: tool/render-widgets-android.sh   ->   PNGs in build/widget-snapshots-android/
set -euo pipefail
cd "$(dirname "$0")/.."

PKG=io.github.ludvigcarlsen.retur
OUT="$(pwd)/build/widget-snapshots-android"
rm -rf "$OUT"; mkdir -p "$OUT"

DEV="$(adb devices | awk '/\tdevice$/{print $1; exit}')"
[ -n "$DEV" ] || { echo "no android device/emulator running"; exit 1; }
adb() { command adb -s "$DEV" "$@"; }

echo "Building + installing (app + test) ..."
set +e
( cd android && ./gradlew :app:installDebug :app:installDebugAndroidTest ) \
  > /tmp/render-widgets-android.log 2>&1
status=$?
set -e
if [ $status -ne 0 ]; then
  echo "gradle failed ($status):"; grep -iE "e: |error:|FAILED" /tmp/render-widgets-android.log | tail -25
  echo "(full log: /tmp/render-widgets-android.log)"; exit $status
fi

echo "Running render test ..."
adb shell am instrument -w -e class "$PKG.RenderWidgets" \
  "$PKG.test/androidx.test.runner.AndroidJUnitRunner" 2>&1 | tee -a /tmp/render-widgets-android.log | grep -iE "OK \(|FAILURES|Error|Tests run" || true

# app stays installed (am instrument doesn't uninstall) -> pull internal files via run-as
for f in $(adb exec-out run-as "$PKG" ls files/widget-snapshots 2>/dev/null); do
  f="${f%$'\r'}"
  adb exec-out run-as "$PKG" cat "files/widget-snapshots/$f" > "$OUT/$f"
done

echo "Done. PNGs:"
ls -1 "$OUT" 2>/dev/null || echo "(none)"
