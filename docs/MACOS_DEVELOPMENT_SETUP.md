# MACOS_DEVELOPMENT_SETUP

Verified environment (this machine): macOS 26.5.2, Apple Silicon (arm64), Godot
4.7.2-stable universal at `tools/bin/Godot.app` (also symlinked `/opt/homebrew/bin/godot`),
Git 2.55, Python 3.14, ffmpeg (for evidence muxing).

```bash
# first time
./scripts/bootstrap.sh          # finds/installs Godot 4.7.2, imports project
./scripts/run.sh                # play (windowed)
./scripts/test.sh               # full gate

# useful headless runs
godot --headless --path . ++ --smoke-test
godot --headless --path . ++ --autoplay-demo            # full runtime QA
godot --path . ++ --autoplay-demo --record              # windowed + PNG/WAV capture
ffmpeg -framerate 12 -i /tmp/tt_recording/frames/%06d.png \
       -i /tmp/tt_recording/audio.wav -c:v libx264 -pix_fmt yuv420p \
       -c:a aac -shortest race.mp4

# dedicated LAN server
godot --headless --path . ++ --server --port 7777 --track meadowrise
```

Native arm64 (no Rosetta). Forward+ renderer. Export: install 4.7.2 export templates once
(Editor → Manage Export Templates), then `./scripts/export.sh`.
