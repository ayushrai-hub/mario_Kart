#!/usr/bin/env bash
# Export release builds. Requires Godot export templates for 4.7.2.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT=""
for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then GODOT="$c"; break; fi
done
[ -z "$GODOT" ] && { echo "Godot not found." >&2; exit 1; }

mkdir -p "$ROOT/export/builds"
PRESETS=("macOS" "Windows Desktop" "Linux")
if [ $# -gt 0 ]; then PRESETS=("$@"); fi

for preset in "${PRESETS[@]}"; do
  echo "--- Exporting $preset ---"
  "$GODOT" --headless --path "$ROOT" --export-release "$preset" "$ROOT/export/builds/TurboTrails_${preset// /}" || echo "Export failed for $preset (are templates installed? Editor > Manage Export Templates)" >&2
done
ls -la "$ROOT/export/builds" 2>/dev/null || true
