# MULTIPLAYER — Turbo Trails

## Model

Godot high-level multiplayer over **ENet**. Authoritative host: the host simulates the
race; clients render snapshots and upload inputs.

- Lobby: create/join by IP:port, LAN auto-discovery via UDP broadcast on port 7778,
  ready states, host-editable rules, racer selection, version/protocol handshake
  (mismatched clients are kicked), duplicate-racer prevention is host-enforced.
- In-race: 15 Hz snapshot broadcast (position/velocity/state/boost); client input intents
  at physics rate (unreliable channel); reliable relay for item spawns & hits.
- Server authority covers: lap completion, checkpoint validation, item grants, hits and
  knockback, finish order, rewards. Clients never self-report results.
- Rate limits: item-use requests ≥350 ms apart per player; lobby actions ≥200 ms.
- Names sanitised (control chars stripped, ≤16 chars).

## Dedicated server

```bash
godot --headless --path . ++ --server --port 7777 \
      --track meadowrise --mode 0 --speed-class 1 --laps 3 \
      --max-players 8 [--password xyz] [--min-ready 2]
```

Launches a headless host that auto-starts when every connected player is ready
(≥ `--min-ready`), fills remaining grid slots with AI, and logs state to stdout.

## Scope & honesty

- Target: **LAN / direct-IP** for 2–8 humans. There is no matchmaking backend, no NAT
  hole-punching and no relay; play over the internet requires port-forwarding or a VPN.
- Session codes are not implemented (no signalling server exists).
- Security assumptions: ENet peers are trusted not to spoof packet contents beyond the
  sanitised fields we parse; run servers on trusted networks.
