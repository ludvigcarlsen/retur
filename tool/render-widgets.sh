#!/usr/bin/env bash
# Render every widget (family x state x light/dark) to PNG, headless.
# Usage: tool/render-widgets.sh   ->   PNGs in build/widget-snapshots/
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="$(pwd)/build/widget-snapshots"
rm -rf "$OUT"; mkdir -p "$OUT"

SIM_ID="$(xcrun simctl list devices booted \
  | grep -oE '[0-9A-Fa-f]{8}-([0-9A-Fa-f]{4}-){3}[0-9A-Fa-f]{12}' | head -1 || true)"
if [ -n "$SIM_ID" ]; then
  DEST="platform=iOS Simulator,id=$SIM_ID"
else
  DEST="platform=iOS Simulator,name=${WIDGET_SIM:-iPhone 16 Pro Max}"
fi

echo "Rendering via $DEST -> $OUT"
set +e
TEST_RUNNER_WIDGET_SNAPSHOT_DIR="$OUT" \
xcodebuild test \
  -workspace ios/Runner.xcworkspace \
  -scheme WidgetSnapshots \
  -destination "$DEST" \
  > /tmp/render-widgets.log 2>&1
status=$?
set -e

if [ $status -ne 0 ]; then
  echo "xcodebuild failed ($status). Last lines:"
  grep -iE "error:|failed|cannot|undefined" /tmp/render-widgets.log | tail -25
  echo "(full log: /tmp/render-widgets.log)"
  exit $status
fi

echo "Done. PNGs:"
ls -1 "$OUT"
