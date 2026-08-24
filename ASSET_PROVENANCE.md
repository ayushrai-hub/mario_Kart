# ASSET_PROVENANCE.md — Turbo Trails

**Every visual, audio and data asset in this repository is an original work created for
this project.** There are no downloaded models, textures, fonts, sounds, music tracks,
fonts or third-party assets of any kind. Nothing is derived from Nintendo or any other
rights-holder's material.

| Asset class | Origin | Source in repo |
|---|---|---|
| Kart & racer meshes | Procedural primitives (Box/Cylinder/Sphere/Capsule/Prism meshes assembled in code) | `gameplay/kart/kart_visual.gd` |
| Track road geometry | Procedural generation from authored control-point curves (`Curve3D` + parallel-transport framing) | `tracks/shared/track_builder.gd`, `data/defs/track_library.gd` |
| Environments / props | Procedural `MultiMesh` prop kits with per-theme palettes | `tracks/shared/environment_kits.gd` |
| Decals | Generated pixel art drawn into `Image` at runtime | `gameplay/kart/kart_visual.gd` (`DecalArt`) |
| UI icons & logo | Original SVG hand-authored for this project | `art/icons/icon.svg` |
| Interface theme | Code-built `Theme` (StyleBoxFlat) | `ui/theme_builder.gd` |
| Sound effects | Runtime FM/additive synthesis from original note tables | `core/synth.gd` (`SFX_DEFS`) |
| Music | Original chord/bass/arpeggio patterns rendered by a built-in sequencer | `core/synth.gd` (`MUSIC_THEMES`) |
| Audio source scripts | Deterministic Python mirror of the synth for provenance/regeneration | `tools/audio_generator/generate_audio.py` |
| Minimaps | Rendered from track curves into `ImageTexture` | `TrackBuilder._build_minimap()` |
| Character portraits/stats | Data tables + procedural colour identities | `data/defs/racer_db.gd` |
| Fonts | Godot 4 default open font (bundled with the MIT-licensed engine) | engine |

## Third-party software

- **Godot Engine 4.7.2 stable** — the runtime/engine only. MIT licence.
  https://godotengine.org
- Standard library tooling: Bash, Python 3 (dev-time only).

## Trademark care

"Turbo Trails" branding, racer names (Pip, Kest, Lyra, Rook, Sable, Bramble, Morrow,
Tundra), chassis names (Zipline … Atlas Six), item names (Flash Fuel … Overdrive Core),
track names (Meadowrise Circuit … Eclipse Relay) and all terminology are original to this
project and safe to publish under the project owner's brand.
