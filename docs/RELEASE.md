# RELEASE — packaging Turbo Trails

## One-time setup
Install Godot **4.7.2** export templates:
Editor → Editor → Manage Export Templates → Download and Install.
(Or download the .tpz from godotengine.org and install offline.)

## Export
```bash
./scripts/export.sh              # macOS + Windows + Linux
./scripts/export.sh "macOS"      # single preset
```
Outputs land in `export/builds/`. The Web preset is intentionally `runnable=false`
until the native builds are validated; enable it in `export_presets.cfg` when desired
(Compatibility renderer fallback is configured via project settings).

## Signing/notarisation (macOS)
Unsigned ad-hoc builds run locally. For distribution, sign with your Developer ID:
```bash
codesign --deep --force --options runtime -s "Developer ID Application: You" export/builds/TurboTrailsmacOS.app
xcrun notarytool submit TurboTrailsmacOS.zip --keychain-profile tt
```

## Versioning
Bump `GameConfig.VERSION` and `NET_PROTOCOL_VERSION` (protocol bump forces client
compatibility kicks). Tag releases `vX.Y.Z`; `CHANGELOG.md` tracks changes.

## Pre-release checklist
- [ ] `scripts/test.sh` green
- [ ] `scripts/simulate_races.sh` all tracks pass
- [ ] Manual pass: split-screen ×4, one LAN host+client, accessibility bundle on
