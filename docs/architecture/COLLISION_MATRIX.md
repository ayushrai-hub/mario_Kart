# COLLISION MATRIX

| Layer | Value | Members | Mask |
|---|---|---|---|
| World | 1 | road/wall/shortcut trimeshes, ramps, rails | — |
| Kart | 2 | KartController bodies | World + Kart |
| Item | 4 | item gates, boost pads, pickups, projectiles | World + Kart |
| Hazard | 8 | (reserved) hazard volumes | Kart |

Rules:
- Karts never collide with Items (gates/pads use signals, not blocking).
- Projectiles scan Kart layer; walls block projectiles via World mask + bounce.
- Probe/AI raycasts use World layer only (mask 1).
- Recovery teleports are position sets; no physics rays during RECOVERING.
