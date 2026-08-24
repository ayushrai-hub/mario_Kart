#!/usr/bin/env bash
# Run Turbo Trails locally.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then
    exec "$c" --path "$ROOT" "$@"
  fi
done
echo "Godot not found. Run scripts/bootstrap.sh first." >&2
exit 1
