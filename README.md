# PROJECT TURBO TRAILS

An **original** 3D arcade kart-racing game built from scratch with Godot Engine 4.7.2.
Eight original racers, twelve chassis, twelve items, twelve procedurally-authored tracks,
three battle arenas, a practice hub, championships, time attack with ghosts, licence
challenges, four-player split screen and LAN/direct-IP multiplayer — all defined as data
and code inside this repository. No third-party or licensed assets are used anywhere.

![status](https://img.shields.io/badge/build-tests%20passing-brightgreen)

## Quick start (macOS / Windows / Linux)

```bash
git clone <this repo> turbo-trails && cd turbo-trails   # or use this folder directly
./scripts/bootstrap.sh     # finds or installs Godot 4.7.2 stable, imports the project
./scripts/run.sh           # play!
```

First launch shows an accessibility-first setup screen, then the title menu.
Keyboard is always Player 1; plug in controllers any time.

## Controls (default, fully remappable in Settings)

| Action | Keyboard | Controller |
|---|---|---|
| Accelerate | W / ↑ | A / RT |
| Brake / Reverse | S / ↓ | B / LT |
| Steer | A D / ← → | Left stick |
| Drift / Hop | SPACE | RB |
| Use item | E | X |
| Swap item slots | Q | Y |
| Look back | C | LB |
| Reset kart | R | Back/Select |
| Horn | H | D-pad Up |
| Pause | ESC | Start |
| Camera toggle | V | D-pad Down |

## Game modes

- **Quick Race** — full rules customisation: laps 1–9, speed class (Rookie/Sport/Hyper),
  AI count & difficulty, item frequency, weather, time of day, hazards, kart collisions,
  rubber-banding, mirror/reverse variants.
- **Circuit Tours** — Discovery / Adventure / Apex, four tracks each, 15-12-10-9-8-7-6-5-4-3-2-1
  scoring, bronze/silver/gold tour medals, resume support.
- **Time Attack** — no items, ghost recording + playback, per-track/class leaderboards,
  split-time aware records.
- **Checkpoint Clash** — sector-based elimination, single track.
- **Battle Arenas** — Core Rush, Crown Circuit, Pulse Tag across three arenas.
- **Drive Park** — compact free-drive practice district with portals into quick races.
- **Licence Challenges** — eight teaching challenges with bronze/silver/gold targets.

## Command-line / dedicated server

```bash
# Dedicated LAN server
godot --headless --path . ++ --server --port 7777 --track meadowrise --laps 3 --speed-class 1 --max-players 8

# Automated race simulation (CI-friendly)
scripts/simulate_races.sh                    # all 12 tracks
scripts/simulate_races.sh aurora eclipse_relay
```

## Development workflow

```bash
./scripts/test.sh              # unit+integration suite, track validator, boot smoke test
./scripts/validate_tracks.sh   # geometry/checkpoint/grid validation for all content
python3 tools/audio_generator/generate_audio.py --out art/generated/audio
```

## Runtime QA & evidence

```bash
godot --headless --path . ++ --autoplay-demo   # scripted full race lifecycle check
godot --path . ++ --autoplay-demo --record     # windowed run + video/audio capture
```
Latest recorded gameplay: `docs/evidence/gameplay_recorded.mp4`.

## Documentation

| Doc | Contents |
|---|---|
| [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md) | Pillars, modes, progression design |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Systems map, data flow, autoloads |
| [docs/TRACK_AUTHORING.md](docs/TRACK_AUTHORING.md) | TrackDef format & generator pipeline |
| [docs/AI_DESIGN.md](docs/AI_DESIGN.md) | AI architecture, difficulties, rubber-banding |
| [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md) | ENet model, authority rules, server flags |
| [docs/TESTING.md](docs/TESTING.md) | Test strategy & how to extend it |
| [docs/RELEASE.md](docs/RELEASE.md) | Export & packaging instructions |
| [docs/CONTROLS.md](docs/CONTROLS.md) | Input system details |
| [docs/CONTENT_MANIFEST.md](docs/CONTENT_MANIFEST.md) | Every piece of content, listed |
| [ACCESSIBILITY.md](ACCESSIBILITY.md) | Accessibility feature reference |
| [ASSET_PROVENANCE.md](ASSET_PROVENANCE.md) | Licence & origin of every asset |
| [PERFORMANCE.md](PERFORMANCE.md) | Budgets & measured numbers |
| [PROGRESS.md](PROGRESS.md) | Honest implementation status |
| [DECISIONS.md](DECISIONS.md) | Key technical decisions & rationale |

## IP notice

Turbo Trails is an original work. It contains no Nintendo or third-party protected
characters, music, tracks, items or imagery. See `ASSET_PROVENANCE.md`.

## Licence

MIT — see `LICENSE`.
