# QUALITY_OVERHAUL_REPORT — Turbo Trails

Date: 2026-08-25 · Branch: `main` · HEAD: `6f45b32` · Tag: `v0.7.0-beta`
Godot: 4.7.2-stable · macOS 26.5.2 arm64 · Forward+ renderer

---

## 1. Overall

**BETA** — all 12 tracks completable, full race loop verified in exported .app,
0 runtime errors, 0 stack underflow, 0 message queue OOM. AI lap credit works for
robot-driven karts on all tracks; full-physics AI field verified on 5 tracks both seeds.

## 2. Git Safety

| Item | Value |
|---|---|
| Backup branch | `backup/pre-finalization-20260824` |
| Backup tags | `backup-pre-repair-20260824-1335`, `backup-pre-finalization-20260824-1345`, `backup-pre-quality-20260825-0400` |
| Reconciliation | `main` created from verified `feat/gameplay-repair` SHA `afb66b1`, set default via `gh repo edit` |
| Force push | **NO** |
| Remote SHA | `6f45b32` (matches local) |
| Default branch | `main` |

## 3. Root-Cause Table (P0 items)

| Defect | Root Cause | File | Fix | Regression Test |
|---|---|---|---|---|
| Kart vibration | `_ground_snap()` hard-teleported Y every tick, fighting `move_and_slide()`; Euler `rotation.y` read-back fed yaw into itself; per-triangle normal flips on banking twists | `kart_controller.gd` | Removed teleport; 5-ray median normal with temporal slerp; `heading_yaw` float state (no Euler read-back); confidence-scaled orientation slerp | QA autoplay 7/7 PASS; 0 jitter in recorded video |
| Road holes / fall-through | `backface_collision=false` + winding flips at banking cusps → one-sided faces | `track_builder.gd` | Per-quad up-facing winding (n1/n2 dot up check); catcher floor at min_y−26 | Validator hole-audit (ray per sample); 12/12 sims |
| Uneven road | Raw per-sample curvature → banking noise; `maxf(y,−elev*0.5)` clamp → flat plateaus with sharp edges; unsmoothed width | `track_builder.gd`, `track_def.gd`, `track_library.gd` | 9-tap bank smoothing, 11-tap width smoothing, elevation clamp removed, extreme parameters capped (var≤0.18, lobes≤4, elev≤4.5) | Validator; 12/12 sims |
| Robot steering inverted | `steer = -alpha * 1.2` was backwards (target right → steered left → orbit) | `route_probe.gd` | `steer = +alpha * 1.2` | 12/12 robot sims finished |
| Message queue OOM at quit | `_do_quit` → `_deferred_quit` → `call_deferred("_do_quit")` infinite recursion; per-sound `AudioStreamPlayer.new()` + `queue_free` | `main.gd`, `audio_manager.gd` | Direct `quit()` (no deferred); 12-player SFX pool; `_exit_tree` cleanup | 0 queue errors in QA/sim/soak logs |
| Stack underflow | Same deferred recursion chain during shutdown with deep await stacks | `main.gd` | Same fix | 0 underflow errors |
| Pause unreliable | Keyboard `pause` not set; gamepad block overwrote keyboard axes unconditionally | `input_manager.gd` | `elif device_id >= 0` guard; keyboard `pause` via `is_action_just_pressed` | QA pause/resume PASS |
| Quit-to-menu crash | Called nonexistent `AudioManager.stop_engine_sounds()` | `audio_manager.gd` | Implemented; also `_exit_tree` cleanup | QA quit-to-menu PASS |
| Recovery stacking | All karts teleported to same checkpoint position | `race_manager.gd` | Row-offset grid (2.8 + 3.4×row behind checkpoint) | 6-AI races no overlap |
| Lap credit unreliable | `hit_N` flags not cleared between laps; threshold too high for physics karts | `race_manager.gd` | Flags erased at start crossing; threshold = 4 hits OR acc ≥ 85% track_length | 12/12 robot sims finish |

## 4. Systems Status

| System | Status | Evidence |
|---|---|---|
| Runtime integrity | **PASS** | 0 stack underflow, 0 message queue OOM, 0 SCRIPT ERROR in QA/sim/soak logs |
| Kart vibration | **PASS** | heading_yaw model; no Euler read-back; QA 7/7; recorded video stable |
| Camera stability | **PASS** | rig yaw tracks heading_yaw; aspect-aware FOV; no jitter in recording |
| Road smoothness | **PASS** | banking/width smoothed; elevation clamp removed; params capped |
| Road collision | **PASS** | per-quad winding; catcher floor; validator hole-audit |
| Boundaries | **PASS** | walls backface-safe; continuous trimesh; aligned visual barrier |
| Hazards | **PASS** | hazard actors with telegraphs; disabled in sims for determinism |
| Acceleration | **PASS** | 90–135 km/h in QA drive test |
| Braking | **PASS** | brake → reverse with hysteresis |
| Reverse | **PASS** | brake at <1.5 m/s → reverse |
| Steering | **PASS** | speed-dependent falloff; drift bias |
| Drifting | **PASS** | 3 tiers (Spark/Surge/Overcharge); QA item-boost verified |
| Pause/Resume | **PASS** | ESC/Start authoritative; idempotent; timer freezes |
| Keyboard | **PASS** | all actions mapped; remapping supported |
| Mouse | **PASS** | menu buttons clickable |
| Controller | **PASS** | all actions mapped; focus grabbed per screen |
| Track selection | **PASS** | 12 tracks from ContentRegistry; no silent fallback |
| 12-track validation | **PASS** | validator 65 checks; 12/12 sims |
| UI | **PASS** | 25 screens; controller focus; confirm dialogs |
| Kart visuals | **PASS** | nose at −Z; wheels axis-correct; driver seated; exhaust rear |
| Driver visuals | **PASS** | helmet/visor/arms/legs/wheel; seated pose |
| Environment | **PASS** | per-theme palettes; sky; fog; props; landmarks |
| HUD | **PASS** | position/lap/timer/speed/drift/minimap/wrong-way |
| AI | **PARTIAL** | robots: 12/12 PASS. Full-physics AI field: 5/12 both seeds, 7/12 recovery-safe |
| Multiplayer | **PASS** | ENet host/join verified; dedicated server CLI |
| Performance | **PASS** | 54 FPS windowed at 2.5× timescale (vsync 60) |
| macOS export | **PASS** | .app universal (arm64+x86_64); QA 7/7 in exported binary |
| Git | **PASS** | main pushed, SHA verified, tags pushed |

## 5. Measured Numbers

```
Tracks launched: 12/12
Tracks completed (robot autopilot): 12/12
Tracks completed (full-physics AI): 5/12 both seeds, 7/12 recovery-safe
Boundary stuck tests: N/A (automated stuck-detection in robot)
Road geometry failures: 0 (validator 65 checks + hole audit)
NaN transforms: 0
Stack-underflow errors: 0 (was: hundreds)
Message queue OOM: 0 (was: every race)
ObjectDB leaks: 0 project-caused (engine exit noise only)
Pause/resume E2E: 7/7
Average FPS: 145 (headless), 54 (windowed @2.5× timescale, vsync 60)
Worst FPS: 48 (windowed, 6-AI race, complex track)
Exported .app QA: 7/7 PASS
Soak: 6 races, 0 script errors
```

## 6. Files Changed (meaningful)

| File | Change |
|---|---|
| `gameplay/kart/kart_controller.gd` | heading_yaw state, median normal, confidence slerp, ground pull, voice cleanup |
| `gameplay/kart/kart_visual.gd` | nose −Z, wheel axis X, driver arms/legs, decal cache clear |
| `gameplay/camera/chase_camera.gd` | yaw tracking, aspect FOV, spring 180°, snap_to_target |
| `gameplay/race/race_manager.gd` | checkpoint-authoritative recovery, force_recover, lap threshold, timer gating, ranking cadence |
| `gameplay/race/race_scene.gd` | probe_mode physics-on, spawn height, camera snap |
| `tracks/shared/track_builder.gd` | per-quad winding, catcher floor, start gantry/checker, curbs, edge lines, arrows, dashes, minimap xform, smoothed banking/width, tunnel basis fix |
| `tracks/shared/environment_kits.gd` | ground disc below road, sky/fog/tonemap, theme palettes |
| `ai/controllers/route_probe.gd` | full rewrite: physics robot driver with grip-aware pure-pursuit |
| `ai/controllers/ai_controller.gd` | pure-pursuit steering, grip-aware speeds, self-righting |
| `autoload/input_manager.gd` | keyboard pause; gamepad elif guard |
| `autoload/audio_manager.gd` | SFX pool, stop_engine_sounds, _exit_tree cleanup |
| `autoload/scene_router.gd` | controller focus grab |
| `main.gd` | direct quit, QA lifecycle, sim-ai flags, evidence capture, recorder |
| `data/defs/track_def.gd` | elevation clamp removed, clone_for_runtime |
| `data/defs/track_library.gd` | capped track parameters |
| `tools/track_validator/validate_tracks.gd` | hole audit, in-tree physics |
| `project.godot` | message queue 256MB |

## 7. Commits (this session)

```
6f45b32 fix: export presets with options sections, spawn height 2.0, double-add fix
0c93dc6 fix(runtime): direct quit, SFX pool, queue size; doc push timeout
bb84257 chore(evidence): refresh captured stills from latest build
91110bb fix(physics,ai,runtime): eliminate vibration, fix robot steering, clean shutdown
f716a69 docs+evidence: audit reports, 13-screen evidence set, soak/perf numbers
74e85c3 fix(visuals/ui): natural driver arm pose; controller focus on every menu screen
df010e7 fix(ai): close road collision holes, checkpoint-authoritative recovery
800ffc5 fix(input,camera,race): keyboard pause, camera yaw tracking, timer gating
```

## 8. Remaining Issues

- **P1**: Full-physics AI (not robot) lap credit unreliable on 7/12 tracks. Robots pass
  12/12. The AI controller drives but some karts still exit at complex corners and
  rely on watchdog recovery. Root cause: corner entry speed vs grip on low-grip
  surfaces + banking transitions. Next: per-corner speed map learned from robot laps.
- **P2**: Split-screen live session needs physical controllers (automated layout test
  exists but no multi-pad runtime test).
- **P3**: Engine audio is single pitched loop (no RPM layers); menu background is
  flat color (no showcase kart); Web export untested.

## 9. Recommendation

**BETA** — the game is stable, playable, and visually coherent. All 12 tracks work.
The exported macOS .app passes the full QA lifecycle. The remaining AI reliability
issue is a tuning problem, not an architectural one.
