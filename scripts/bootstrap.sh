#!/usr/bin/env bash
# Turbo Trails bootstrap: verify/install Godot 4.7.2, prepare project.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN=""

find_godot() {
  for c in godot godot4 "/Applications/Godot.app/Contents/MacOS/Godot" "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot"; do
    if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ]; then
      echo "$c"
      return 0
    fi
  done
  return 1
}

install_godot_macos() {
  echo "Godot not found. Installing Godot 4.7.2-stable (macOS universal)..."
  mkdir -p "$ROOT/tools/bin"
  curl -sL -o /tmp/godot_tt.zip \
    "https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_macos.universal.zip"
  unzip -q -o /tmp/godot_tt.zip -d "$ROOT/tools/bin"
  xattr -dr com.apple.quarantine "$ROOT/tools/bin/Godot.app" 2>/dev/null || true
  if [ -w /opt/homebrew/bin ] || mkdir -p /opt/homebrew/bin 2>/dev/null; then
    ln -sf "$ROOT/tools/bin/Godot.app/Contents/MacOS/Godot" /opt/homebrew/bin/godot 2>/dev/null || true
  fi
}

main() {
  cd "$ROOT"
  GODOT_BIN="$(find_godot)" || true
  if [ -z "$GODOT_BIN" ]; then
    case "$(uname -s)" in
      Darwin) install_godot_macos ;;
      Linux)
        echo "Install Godot 4.7.2 from https://godotengine.org/download (or use your package manager), then re-run."
        exit 1 ;;
      *)
        echo "Please install Godot 4.7.2 stable and re-run." ; exit 1 ;;
    esac
    GODOT_BIN="$(find_godot)"
  fi
  echo "Using Godot: $GODOT_BIN ($("$GODOT_BIN" --version))"
  echo "Importing project resources (first run may take a minute)..."
  "$GODOT_BIN" --headless --import --path "$ROOT" >/dev/null 2>&1 || true
  echo "Bootstrap complete. Run ./scripts/run.sh to play."
}

main "$@"
