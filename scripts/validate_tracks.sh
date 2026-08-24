#!/usr/bin/env bash
# Validate all track definitions and geometry headlessly.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then
    exec "$c" --headless --path "$ROOT" -s res://tools/track_validator/validate_tracks.gd
  fi
done
echo "Godot not found. Run scripts/bootstrap.sh first." >&2
exit 1
