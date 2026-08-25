# KNOWN_ISSUES

## Open
0. **Git push timeout (P0 infra)** — `git push origin main` times out after 600s.
   Local main = bb84257 (all tests green). Remote main = afb66b1 (previous stable).
   The 2 unpushed commits contain physics/AI fixes + evidence PNGs (~1.2MB).
   Fix: retry `git push origin main` when network is stable, or use SSH remote.
   All code is committed locally; no work is lost.
1. **Physics-AI lap robustness (P1)** — pure-pursuit AI drives/overtakes/recovers, but
   some karts still exit at specific seam/curve sections and rely on watchdog recovery;
   a full 6-AI physics field does not always credit all laps. CI uses deterministic
   RouteProbe validation (green). Repro: `++ --sim-ai --track meadowrise --laps 1`.
2. **Export smoke (P2, blocked)** — export templates not installed; download aborted by
   operator. `scripts/export.sh` ready; needs one manual template install.
3. **Split-screen live session (P2)** — layout/HUD verified in code+headless; a scripted
   4-pad runtime session isn't automated (needs physical devices).
4. Minor: physics-AI pace is ~15–25 % below probe baseline on tight corners.

## Fixed this session (for history — see GAMEPLAY_AUDIT_AND_FIX_REPORT.md)
Input pump clobbering, reversed kart nose, nose-mounted camera, euler yaw feedback,
buried road sections, unsmoothed banking/width, pause overlay under paused tree,
quit-crash on missing audio API, recovery stacking, lap-flag persistence, wall winding,
wheel axis, driver seating.
