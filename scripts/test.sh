#!/usr/bin/env bash
# Run the full automated test suite: unit + integration + track validation.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT=""
for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then GODOT="$c"; break; fi
done
[ -z "$GODOT" ] && { echo "Godot not found. Run scripts/bootstrap.sh first." >&2; exit 1; }

FAIL=0

echo "=== [1/3] Unit & integration tests ==="
"$GODOT" --headless --path "$ROOT" -s res://tests/run_all.gd || FAIL=1

echo "=== [2/3] Track validator ==="
"$GODOT" --headless --path "$ROOT" -s res://tools/track_validator/validate_tracks.gd | tail -1 || FAIL=1

echo "=== [3/3] Boot smoke test ==="
timeout 120 "$GODOT" --headless --path "$ROOT" ++ --smoke-test | grep -E "\[smoke\]" || FAIL=1

if [ "$FAIL" -eq 0 ]; then
  echo "ALL TEST SUITES PASSED"
else
  echo "SOME SUITES FAILED" >&2
fi
exit $FAIL
