# CHANGELOG

## 0.6.0-beta — reliability & release-engineering pass
- AI: pure-pursuit rewrite (frame-consistent alpha steering), surface-grip corner speeds,
  predictive braking, self-righting, checkpoint-authoritative recovery (no stale-history
  teleports), catcher floor under every track, per-quad up-facing road collision
  (kills fall-through holes), watchdog below-road detection.
- Full-physics AI matrix: 5/12 tracks × 6 AI complete both seeds; remaining 7 keep race
  sane via recovery but lap credit not guaranteed (documented PARTIAL).
- Fixed: tunnel look_at crash spam; driver arm pose; menu controller focus (first button
  grabbed on every screen); minimap panel; start-line checker scale; gantry size.
- Tooling: `--evidence` captures 13-screen evidence set; `--sim-ai` stress runner with
  seeds/ai-count flags; validator road-hole ray audit; `--record` in-engine video/audio.
- Verified: 94/94 unit+integration, validator 65+hole audit, 12/12 probe sims,
  QA autoplay lifecycle (windowed + headless), 6-race soak (0 script errors),
  ENet host/client join, windowed perf 54 FPS at 2.5× time-scale (vsync 60).
- Git: `main` created at verified SHA, made default branch; backup tags pushed.

## 0.5.0-playable — first playable
See GAMEPLAY_AUDIT_AND_FIX_REPORT.md.
