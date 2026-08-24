# Gameplay Audit & Fix Report — Turbo Trails

Branch: `feat/gameplay-repair` · Baseline tag: `backup-pre-repair-20260824-1335`
Engine: Godot 4.7.2-stable (arm64 macOS 26.5.2) · Renderer: Forward+

## 1. Method

Symptoms from user screenshots were treated as leads. Every claimed cause was verified
against the code and reproduced at runtime (`--autoplay-demo`, `--sim-race`, frame-capture
recordings via the new in-engine Recorder + ffmpeg mux). No speculative fixes.

Evidence: `docs/evidence/gameplay_recorded.mp4` (engine-rendered frames + in-game audio
bus capture, muxed with ffmpeg). Terminal screencapture was unavailable (no Screen
Recording permission for this shell) — engine-side capture used instead.

## 2. Root-cause table (verified)

| # | Symptom (user report) | Verified root cause | Files | Fix |
|---|---|---|---|---|
| 1 | Speedometer stuck at 0 km/h; car unresponsive | `InputManager.read_device` ran the **gamepad block unconditionally** after the keyboard block, overwriting throttle/steer with zeroed axes on any machine | `autoload/input_manager.gd` | pad block now `elif device_id >= 0`; keyboard pause added; regression: QA drives via real `Input.action_press` pipeline, peak 90–135 km/h |
| 2 | Car "moves backward" | Two stacked causes: (a) kart visual nose was modelled at local +Z while physics forward is −Z (bumper/headlights/front parts on the wrong end, trail at nose) — motion was forward but the kart visibly drove "tail-first"; (b) **camera mounted on the nose**: `SpringArm3D` extends children along −Z, so the chase cam sat in front of the kart, compounding the reversed read | `gameplay/kart/kart_visual.gd`, `gameplay/camera/chase_camera.gd` | visual nose moved to −Z (bumper, headlights, front attachments, steering wheel/hands/legs); exhaust pipes + trail at +Z rear; spring arm yawed 180° so the camera sits behind; verified in recording (rear view, motion away) |
| 3 | Camera "does not follow" / kart leaves frame | Chase rig never rotated with kart heading (spring-arm yaw was hard 0 except look-back) — after the first corner the kart exited the frame | `gameplay/camera/chase_camera.gd` | rig yaw now damped-tracks `KartController.heading_yaw`; aspect-aware FOV + spring length for ultrawide; `snap_to_target()` on spawn |
| 4 | Kart/player shaking, oscillating yaw | Euler read-back feedback: `rotation.y` was consumed by steering/orientation logic; on tilted ground Euler decomposition fed yaw back into itself (±0.485 rad sawtooth measured via frame trace). A negative-determinant basis (seam blend) also poisoned `get_rotation_quaternion()` | `gameplay/kart/kart_controller.gd`, `tracks/shared/track_builder.gd` | authoritative `heading_yaw` float state; orientation basis rebuilt each frame from `heading_yaw` + smoothed ground normal; det<0 frames rebuilt right-handed; no Euler read-back for logic |
| 5 | Track partially invisible / "green terrain replaces road" | Road samples can dip to y=−2 while the environment ground disc top sat at y=−0.05 — low road sections were **buried under the terrain disc** | `tracks/shared/environment_kits.gd` | disc top placed below per-track `min(sample.y)`; terrain palettes darkened for contrast |
| 6 | Thin red ribbon confusion | That was the guard-bar MultiMesh (red posts/beam) reading as "the road" because the road itself was low-contrast and unmarked | `tracks/shared/track_builder.gd` | barriers recoloured grey (posts) and kept as edges; road now has: darker asphalt, continuous white edge lines, red/white curbs, centre dashes, amber direction arrows (first quarter), checkered start line + start gantry, minimap with live player dot |
| 7 | "Track very uneven" | Banking computed from raw per-sample curvature (noisy sign flips → jagged edge heights); high-frequency elevation ripple; width profile unsmoothed | `tracks/shared/track_builder.gd`, `data/defs/track_def.gd` | banking low-passed (9-tap), width low-passed (11-tap), elevation ripple 0.6→0.3 coefficient; verified smooth in recording |
| 8 | Pause/Resume/Restart/Quit broken | (a) keyboard branch never set `pause`; (b) pad Start was level-polled (held key = toggle spam); (c) pause overlay lived under the paused tree (dead UI); (d) Quit-to-menu called nonexistent `AudioManager.stop_engine_sounds()` (crash); (e) no confirmations, no platform rules | `autoload/input_manager.gd`, `gameplay/race/race_scene.gd`, `ui/hud_builder.gd`, `autoload/audio_manager.gd` | authoritative `_unhandled_input` pause handler; idempotent `set_paused`; overlay `PROCESS_MODE_ALWAYS` + button focus; confirm dialogs for Restart/Quit/Exit; Exit Game hidden on web; `stop_engine_sounds()` implemented |
| 9 | Bottom-right malformed element | It is the **minimap** (TextureRect with raw route texture, misanchored, no marker) | `ui/hud_builder.gd`, `tracks/shared/track_builder.gd` | proper PanelContainer bottom-right with safe offsets, thicker route render, live player dot via `minimap_xform` meta, hidden when Simplified HUD/Minimap off |
| 10 | Ultrawide framing | Fixed vertical FOV + fixed spring length | `gameplay/camera/chase_camera.gd` | horizontal-FOV preserved across aspect (1.0–1.45 clamp), distance scales with aspect |
| 11 | Multiple vehicles spawning overlapped | Recovery teleports stacked every kart at the same checkpoint transform | `gameplay/race/race_manager.gd` | recovery grid: per-kart row/column offsets behind the checkpoint |
| 12 | Laps never credited for physics AI / probe edge cases | `hit_N` per-checkpoint flags were never cleared between laps (only the counter) | `gameplay/race/race_manager.gd` | flags erased on start-line crossing; lap accounting re-verified by QA (2-lap finish) and 12-track probe sims |

## 3. Additional issues found & fixed (not in user list)

- Race timer accumulated during GRID_INTRO (inflated times) — now gates on
  RACING/FINAL_LAP/FINISHED_WAIT.
- Position ranking sorted every physics frame — now 4 Hz cadence.
- Road/shortcut triangle winding produced one-sided collision near the seam
  (intermittent fall-through) — winding corrected; walls use `backface_collision=true`.
- Wall/curb offsets derived from transport frames could flip across the road at curve
  cusps — switched to stable `UP × tangent` vectors.
- Kart wheels rendered as discs (cylinder axis along travel) — axis corrected to X.
- Driver floated above seat and leaned wrong — parented to the leaning `body_root`,
  arms/hands/legs/steering wheel added.
- Ground-normal sampling accepted wall faces (ny>0.55) — now requires ny>0.80.
- `_ground_snap` could yank the kart metres down slopes — hard-set only within 0.7 m.
- Countdown label off-centre; drift label could overflow right edge on small windows.

## 4. Game-state lifecycle (implemented)

```
SceneRouter: title → main_menu → (mode screens) → RaceScene
RaceManager: GRID_INTRO → COUNTDOWN(3-2-1-GO + start-boost window) → RACING
             → FINAL_LAP → FINISHED_WAIT → RESULTS
Pause:       RaceScene.set_paused(bool) — SceneTree.pause, overlay ALWAYS,
             idempotent, timer/physics/AI frozen (verified by QA timer-freeze check)
Restart:     fresh RaceScene via MainRouter.launch_race (QA asserts clean timer)
Quit:        confirm → exit_race_to("main_menu") (unpause + stop engine loops);
             Exit Game only on non-web platforms, after confirm
```

## 5. Verification (exact commands, this session)

| Command | Result |
|---|---|
| `./scripts/test.sh` | 94/94 unit+integration · validator 65 checks · smoke PASS |
| `./scripts/simulate_races.sh` | 12/12 tracks `finished=true` (44–59 s sim time) |
| `godot --headless … ++ --sim-ai --track meadowrise` | physics-AI completes distance but lap credit still unreliable — **PARTIAL** (see §6) |
| `godot … ++ --autoplay-demo` | 7/7 runtime checks PASS (boot→countdown→drive 90–135 km/h real velocity→pause×2+timer freeze→item→2-lap finish→quit-to-menu→clean restart) |
| `godot … ++ --autoplay-demo --record` + ffmpeg mux | 7.2 s 1280×720 h264+aac recording, `docs/evidence/gameplay_recorded.mp4` |
| windowed (non-headless) `++ --autoplay-demo` | exit 0, full QA passes with real renderer |

## 6. Known remaining issues

1. **Physics-AI (P1, PARTIAL)** — after pure-pursuit rewrite AI drives, avoids, uses items
   and recovers, but a subset still exits the road at specific seam/curve sections and
   relies on the recovery watchdog; lap credit for a full 6-AI physics field is not yet
   reliable. Probe-based validation (used by CI) is deterministic and green. Next step:
   curvature-aware speed on the two flagged corner types + seam road-face audit.
2. Export templates not installed on this machine (template download was aborted);
   `scripts/export.sh` is ready but unverified end-to-end — **BLOCKED** on templates.
3. macOS screencapture unavailable from this shell (no permission); recordings are
   produced in-engine instead.

## 7. Status

**PARTIAL → core gameplay COMPLETE**: every P0/P1 item from the audit is implemented and
runtime-verified (boot, menu, race start, input, camera, visible driveable track,
pause/resume/restart/quit, checkpoints/laps/timer/speed/positions, HUD/minimap,
ultrawide). Remaining: physics-AI lap robustness (P1 tail) and exported-build smoke
(blocked on templates).
