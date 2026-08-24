# KART_PHYSICS — architecture decision

## Chosen model
`CharacterBody3D` + custom arcade integrator (`KartController._physics_process`).

## Why not VehicleBody3D / RigidBody3D
Arcade kart needs: deterministic drift slip, instant hop, wall-drive/rail states,
frame-rate-stable recovery teleports, and network-authoritative simplicity. A rigid-body
raycast car fights every one of those. CharacterBody gives full ownership of motion via
`velocity` + `move_and_slide()` with zero competing integrators.

## Transform ownership (the shaking-bug contract)
- **Physics state**: `velocity`, `heading_yaw` (float, authoritative heading),
  `global_position` — written ONLY inside `KartController._physics_process`
  (plus recovery/watchdog, which route through `request_recovery`).
- **Orientation**: rebuilt each frame from `heading_yaw` + smoothed `ground_normal`.
  Euler angles are never read back for logic.
- **Visuals** (`KartVisual`, child): lean/bob/wheel-spin in `_process` — may never write
  physics-body transforms.
- **Camera** (`ChaseCamera`, world-space rig): tracks `heading_yaw` + position with
  damping; never parents to the kart.

## Motion model (per physics tick, grounded)
```
accel      = accel_power * surface.accel * (1 - 0.65*speed/eff_top)
planar    += fwd * accel * delta * (1.35 - 0.5*speed/eff_top)      # throttle
planar     = coast/brake/reverse branches
lateral   -= right * (planar·right) * lateral_keep                  # grip
turn       = steer_in * yaw_rate(speed) [+ drift bias]
heading_yaw = wrap(heading_yaw - turn)
gravity/snap: ray down; hard-set only within 0.7 m; else vy -= g
```
Drift: hop gate (speed>35 % top, steer>25 %) → energy from quality×speed → tiers
Spark/Surge/Overcharge → boost on release. All timers use `delta` (frame-rate safe).

## Ground model
5-ray fan (centre + 4 offsets), normal accepted only if `ny > 0.8` (walls rejected),
smoothed by orientation slerp. `floor_max_angle` 58°, snap length 0.6.

## Recovery
Watchdog (manager): dist-to-route > limit or y < −14 → `request_recovery(true)` →
checkpoint-grid transform (row/column offsets, no stacking), heading re-aligned to
tangent, velocity zeroed, 0.8 s RECOVERING state, 2 s invulnerability.
