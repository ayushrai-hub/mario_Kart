# CONTROLS — Turbo Trails

Actions are registered at runtime by `InputManager` (no engine InputMap file needed),
so remaps persist via settings and hot-plug works everywhere.

| Action | Default keys | Default pad | Notes |
|---|---|---|---|
| accelerate | W, ↑ | A / RT | analog-safe |
| brake | S, ↓ | B / LT | below ~1.5 m/s becomes reverse |
| steer_left/right | A/D, ←/→ | left stick | sensitivity slider |
| drift_hop | SPACE | RB | hop → hold to drift |
| use_item | E | X | active slot |
| swap_item | Q | Y | swaps active/reserve |
| look_back | C | LB | spring camera flip |
| reset_kart | R | Back/Select | manual recovery |
| horn | H | D-pad Up | cosmetic loadout horn |
| pause | ESC | Start | owner = pausing player |
| camera_toggle | V | D-pad Down | chase distance preset |

Local multiplayer assigns one device per human in the Device Assignment screen;
keyboard is always Player 1. Assists (auto-accelerate etc.) apply globally; per-profile
overrides are stored but applied globally in this release.

Remap API: `InputManager.remap_action(action, event)` / `reset_action(action)`.
