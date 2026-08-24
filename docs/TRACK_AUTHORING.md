# TRACK_AUTHORING — Turbo Trails

Tracks are **data, not hand-built scenes**. `TrackDef` (data/defs/track_def.gd) holds
control points plus feature lists; `TrackBuilder` deterministically generates everything
at load: road mesh + trimesh collision, edge walls & posts, start grid (12 slots),
ordered checkpoints, item gates, boost pads, ramps, tunnels, water zones, grind rails,
wall-drive strips, hazard actors, shortcut branches and the minimap texture.

## Authoring a track

```gdscript
static func _mytrack() -> TrackDef:
    var t := _base("mytrack", "My Track", "Description.", "adventure", "canyon", 3)
    t.points = TrackDef.generated_loop(radius=120.0, variation=0.22, lobes=5,
                                       seed_value=303, elev_amp=7.0)
    t.base_width = 12.0
    t.boost_pads  = [{"t": 0.26}]
    t.ramps       = [{"t": 0.42}]
    t.tunnels     = [{"t": 0.33, "len": 0.07}]
    t.wall_drives = [{"t": 0.58, "len": 0.06}]
    t.shortcuts   = [{"entry_t": 0.78, "exit_t": 0.88}]
    t.hazards     = [{"type": "rockfall", "t": 0.4, "period": 13.0}]
    t.surface_zones = [{"surface": "sand", "t0": 0.47, "t1": 0.56}]
    t.weathers = ["clear", "sand_gust"]; t.times = ["day", "sunset"]
    t.prop_seed = 303
    return t
```

`t` values are normalised positions along the loop (0..1). `generated_loop` produces a
closed control ring; hand-authored point arrays are equally valid (`TrackDef.points`).

## Surfaces

14 surface types in `SurfaceDB.SURFACES` each define grip/accel/top-speed/steering/drift
multipliers, tyre relief key, particles, wheel-sound variant and AI speed factor.
Zones map normalised ranges to surfaces; off-road is implicit beyond the half-width.

## Hazards

HazardActor maps design names to motion patterns (drop/sweep/cross/gust/barrier/pulse/
collapse) with a mandatory telegraph phase (light + sound ≥1.4 s, slower under
flash-reduction). Damage/knockback per pattern.

## Validation

`scripts/validate_tracks.sh` builds every definition headlessly and asserts:
unique ids, ≥12 grid slots, ordered checkpoints, gates present, ≥9 recovery points,
length sanity, valid surface ids, shortcut entry<exit (no checkpoint bypass), arenas
build, drive-park portals exist. `scripts/simulate_races.sh` then drives every track to
completion through the real RaceManager using deterministic RouteProbe drivers.
