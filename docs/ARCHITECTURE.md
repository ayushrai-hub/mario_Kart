# ARCHITECTURE — Turbo Trails

## Layer map

```
main.gd (entry, CLI modes: game | smoke-test | sim-race | server | net-selftest)
├── autoload/            singletons (order matters)
│   EventBus             typed signals for cross-system events
│   GameConfig           branding, version, physics layers, tunables
│   GameState            pending race params, speed classes, enums, local players
│   SceneRouter          screen stack; mounts UI screens or the RaceScene
│   SaveManager          profiles, atomic saves, migrations, records, ghosts
│   SettingsManager      defaults tree + appliers (video/audio/input)
│   InputManager         runtime InputMap registration, remapping, device polling
│   AudioManager         buses, SFX cache, music sequencer, engine voices
│   ContentRegistry      aggregates all data DBs
│   ProgressionManager   xp/tokens/unlocks/achievements
│   NetManager           ENet lobby, discovery beacon, dedicated server hooks
├── data/defs/           pure data (no scene-tree deps)
│   racer_db chassis_db cosmetic_db item_db surface_db track_def track_library
├── tracks/shared/       TrackBuilder, EnvironmentKits, HazardActor
├── gameplay/
│   kart/                KartController (CharacterBody3D), KartVisual
│   camera/              ChaseCamera rig
│   items/               ItemSystem (per-kart) + ItemWorld (world-side entities)
│   race/                RaceScene assembler + RaceManager rules engine
│   recovery/            RecoveryManager ring-buffer of safe transforms
├── ai/controllers/      AIController (physics AI), RouteProbe (deterministic validation)
├── battle/modes/        BattleModes controller (Core Rush / Crown / Pulse Tag)
├── modes/               MainRouter flow glue, Splitscreen, ChallengeRunner, ghosts
├── multiplayer/         RaceSync snapshots/inputs/event relay
├── ui/                  ThemeBuilder, ScreenFactory (all menus), HUDBuilder, GaragePreview
├── core/                MathX utilities, Synth audio DSP, StateMachine, DeleteConfirm
└── tools/ tests/ scripts/ docs/
```

## Race lifecycle

1. `GameState.pending_race` is filled by any mode entry point.
2. `MainRouter.launch_race` → `RaceScene.create(params)` mounted by SceneRouter.
3. `RaceScene._ready`: clone TrackDef → `TrackBuilder.build()` produces root node,
   samples/frames/tangents, 12-slot grid, ordered checkpoints, item gates, recovery
   points, minimap texture and shortcut branches.
4. Roster built (locals/net/AI), karts spawned at grid slots with per-kart systems.
5. Cameras & HUDs: 1 player = direct camera+HUD; N players = Splitscreen SubViewports.
6. `RaceManager.start_race_sequence()`: GRID_INTRO → COUNTDOWN (start-boost window) →
   RACING → FINAL_LAP → RESULTS. Positions use lap × cp-progress × frac-to-next-cp,
   never raw distance to finish.
7. Results emit `EventBus.race_finished`; HUD results layer handles rewards, tour
   standings, records.

## Authority model

- Single player & LAN host: host simulates everything (`RaceManager.is_authority`).
- Clients send input intents via `RaceSync._upload_input` (unreliable); host broadcasts
  15 Hz snapshots applied to remote karts. Events (item spawns/hits) relay reliably.

## Determinism

- All randomness flows through seeds stored in race params (`seed`).
- `RouteProbe` provides deterministic route-following used by CI simulations.
