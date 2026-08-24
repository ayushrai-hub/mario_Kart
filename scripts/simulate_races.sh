#!/usr/bin/env bash
# Simulate full AI races on every track (deterministic route-probe drivers).
# Usage: scripts/simulate_races.sh [track ...]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT=""
for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
  if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then GODOT="$c"; break; fi
done
[ -z "$GODOT" ] && { echo "Godot not found. Run scripts/bootstrap.sh first." >&2; exit 1; }

TRACKS=(meadowrise copperport sunstone neon_junction glacier verdant_vaults clockwork_carnival stormwall emberworks cloudspire aurora eclipse_relay)
if [ $# -gt 0 ]; then TRACKS=("$@"); fi

FAIL=0
for t in "${TRACKS[@]}"; do
  echo "--- $t ---"
  timeout 240 "$GODOT" --headless --path "$ROOT" ++ --sim-race --track "$t" --laps 1 2>/dev/null | grep "\[sim\]" | tail -1 || { echo "$t: FAILED"; FAIL=1; }
done
if [ "$FAIL" -eq 0 ]; then echo "ALL TRACK SIMULATIONS PASSED"; else echo "SIMULATION FAILURES PRESENT" >&2; fi
exit $FAIL
