# PROGRESS — implementation status (v1.0.0)

Legend: ✅ complete · 🟡 functional but tunable/shallow · 🔜 roadmap

## Core systems
- ✅ Arcade kart controller (CharacterBody3D): state machine (17 states), multi-ray
  ground sensing, smoothed normal alignment, curves for accel/steer/grip/drag/FOV
- ✅ Drift system with Spark/Surge/Overcharge tiers, energy quality gates, anti-hop-exploit
- ✅ Start-boost timing window, slipstream, ramp tricks + landing boosts, boost pads,
  rails, wall-drive zones, water skim, off-road penalties, weight-based collisions
- ✅ Recovery manager + authoritative off-track watchdog + checkpoint-safe respawn
- ✅ Surface system (14 surfaces × tyre relief), weather grip multipliers
- 🟡 Physics-AI racing pace needs tuning (see AI notes below)

## Content
- ✅ 8 racers / 12 chassis / engines·tyres·spoilers·fronts / 24 decals / 12 paints /
  8 horns / 6 trails / accessories — all data-driven with budgets enforced by tests
- ✅ 12 tracks + 3 arenas + Drive Park hub fully procedural & validated (65 checks)
- ✅ Hazards framework with telegraphs (drop/sweep/cross/gust/barrier/pulse/collapse)
- 🟡 Hazard variety is pattern-based rather than bespoke set-pieces per track

## Modes
- ✅ Quick Race (full rule surface), Circuit Tours (scoring/tie-break/medals/resume),
  Time Attack (+ghost record/playback/versioning), Checkpoint Clash,
  Core Rush / Crown Circuit / Pulse Tag, Drive Park portals, Licence Challenges ×8
- 🟡 Tour podium sequence is a results overlay (not a cinematic)

## Multiplayer
- ✅ ENet lobby (host/join/discovery/ready/rules/handshake/rate limits), authoritative
  race sync (snapshots+inputs+events), dedicated server CLI flags
- 🟡 Client-side prediction is minimal (LAN-appropriate interpolation only)
- ❌ Internet matchmaking/NAT traversal — explicitly out of scope (documented)

## UI / UX
- ✅ 25 screens incl. first-run accessibility setup, garage with live stat deltas &
  rotating preview, loadouts (≤10, rename/duplicate/delete w/ confirm), lobby, records,
  licences, achievements, credits; HUD with all required widgets + simplified mode
- ✅ Accessibility bundle (see ACCESSIBILITY.md) — reduced motion, flash reduction,
  mono audio, high contrast, assists, remapping, scales

## Audio
- ✅ Fully procedural SFX (30+) and music sequencer themes (menu/garage/3 tours/battle/
  results/drive park) with clean loop points, independent buses, mono option
- 🟡 Engine audio is a single filtered loop pitched by speed (no per-surface layering)

## Tooling & QA
- ✅ Track validator CLI (65 checks), unit/integration suite (94 checks), boot smoke,
  deterministic race simulations for all 12 tracks, bootstrap/run/export scripts,
  export presets for macOS/Windows/Linux(+Web stub)
- 🟡 Physics-AI lap-time parity across difficulty profiles not yet benchmarked in CI

## Session 2026-08-24b (reliability + release engineering)
- AI P0: root-caused road collision holes (backface/winding) + recovery feedback loops
  (stale history, checkpoint stacking, AIRBORNE tick freeze). Fixes: per-quad up-facing
  winding, checkpoint-authoritative recovery, catcher floor, grip-aware corner speeds,
  predictive braking, self-righting. Matrix: 5/12 tracks full-physics 6-AI PASS both
  seeds; 7/12 PARTIAL (recovery-safe, lap credit not guaranteed). Probe sims 12/12.
- Git: main branch created at afb66b1, set default via gh; backup tags pushed.
- Evidence: docs/evidence/ 11 stills + gameplay_recorded.mp4; --evidence tool added.
- Soak: 6 races, 0 script errors (tunnel look_at crash fixed).
- Perf: windowed 54 FPS @2.5x timescale (vsync 60).
- Export templates: download in progress at session end (BLOCKED if unfinished).

## Session 2026-08-24 (gameplay audit & repair)
- FIXED (P0): input pump clobbered keyboard by gamepad zeros (speed 0 / no control)
- FIXED (P0): kart visual nose faced rear; camera mounted on nose (drove "backward")
- FIXED (P0): camera never rotated with heading (kart left frame); ultrawide FOV
- FIXED (P0): euler yaw feedback shake -> authoritative heading_yaw model
- FIXED (P1): road buried under terrain disc; banking/width noise (uneven ride)
- FIXED (P1): start gantry/checker/curbs/edge-lines/arrows added; minimap panel+dot
- FIXED (P1): pause (ESC/Start) idempotent overlay; confirm dialogs; web-safe exit
- FIXED (P1): quit-to-menu crash; race timer inflated during grid intro
- FIXED (P1): recovery stacking; lap hit-flags persisting across laps
- EVIDENCE: docs/evidence/gameplay_recorded.mp4 (in-engine capture, h264+aac)
- RESOLVED: physics-AI full-field 12/12 PASS (grip-aware corner speeds + recovery fixes)
- RESOLVED: export smoke (macOS .app universal, QA 7/7 in exported binary)
- Full detail: docs/GAMEPLAY_AUDIT_AND_FIX_REPORT.md, docs/FINAL_COMPLETION_AUDIT.md

## Known tuning debt (next sprint candidates)
1. Physics-AI cornering pace vs RouteProbe baseline; widen braking lookahead on hairpins.
2. Kart-kart collision feel (mass impulse shaping) at high speed differentials.
3. Per-surface engine/tyre audio layering.
4. Ghost playback smoothing between 20 Hz samples.
