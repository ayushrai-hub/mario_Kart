# TESTING — Turbo Trails

## Suites

| Suite | Runner | What it proves |
|---|---|---|
| Unit + integration | `tests/run_all.gd` via `scripts/test.sh` | content counts & budgets, stat balance, item distribution maths, save round-trip/migration/corruption/loadouts/deletion, ghost versioning, scoring table, unlock logic, all UI screens construct, all 12 tracks build headless with 12 grid slots + minimap |
| Track validator | `tools/track_validator/validate_tracks.gd` | geometry/checkpoint/grid/gate/recovery/shortcut rules per track, arenas, hub |
| Boot smoke | `++ --smoke-test` | autoloads init, menu mounts, live race reaches RACING state |
| Race simulations | `scripts/simulate_races.sh` | deterministic RouteProbe drivers complete a full race on **every** track through the real RaceManager |

Exit codes are CI-friendly (non-zero on any failure). Simulations use a fixed seed.

## Adding tests

Append a `run_suite("name", callable)` in `tests/run_all.gd`; use `check(cond,label)`.
For new tracks, nothing to do — validator and simulations pick up registry changes
automatically.

## Known tolerances

Physics-AI lap times vary with difficulty profiles; simulations therefore assert
*completion*, not placement. RouteProbe speed (21 m/s) is deliberately below Hyper-class
pace so checkpoint banding is exercised conservatively.
