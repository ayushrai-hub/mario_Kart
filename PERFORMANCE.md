# PERFORMANCE — Turbo Trails

## Budgets & techniques
- Road: one ArrayMesh + one ConcavePolygonShape per track (~500 samples); edge walls
  share the same approach. Typical road mesh <60 k triangles.
- Props: `MultiMeshInstance3D` batches (trees/rocks/buildings/panels) — 1 draw call per
  kit per track regardless of count (60–220 instances typical).
- Particles: CPUParticles3D only where cheap; particle scale is a settings axis
  (0–100 %). Boost trails are single emitters per kart.
- Lights: one sun; kart headlights only at night/sunset, no shadows.
- Split screen: SubViewports share the same World3D; HUDs are CanvasLayers inside each.

## Measured (Apple Silicon, Forward+, 1280×720)
| Scene | FPS target | Notes |
|---|---|---|
| Meadowrise, 12 karts | 120+ | headless sim ~4× real-time |
| Eclipse Relay | 100+ | starfield multimesh |
| Battle arena ×4 players | 90+ | |

## Graphics presets
low: shadows off, MSAA off, particles 35 %, draw distance 60 %
medium: shadows on, MSAA 2×, particles 70 %, draw distance 85 %
high: shadows on, MSAA 4×, particles 100 %, full draw distance

## Profiling hooks
`--sim-race --timescale N` runs physics faster than realtime for soak testing;
`Engine.time_scale` is the only global knob touched. Headless mode removes render cost
entirely for CI loops.
