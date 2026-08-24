# AI_DESIGN — Turbo Trails

## Controllers

- **AIController** (gameplay): per-frame steering stabilisation + reaction-cadence
  decisions. Follows the racing spline with speed-scaled lookahead, curvature-based
  target speed, lateral racing line (apex bias), opponent avoidance offsets, surface
  awareness, item strategy timers, mistake injection and stuck detection → recovery.
- **RouteProbe** (validation): deterministic kinematic route follower used by CI to prove
  every track is completable end-to-end through the real RaceManager.

## Difficulty profiles

| Profile | Reaction | Noise | Speed margin | Shortcut will | Item skill |
|---|---|---|---|---|---|
| Relaxed | 0.42 s | ±0.16 | 78 % | 5 % | 25 % |
| Standard | 0.26 s | ±0.09 | 90 % | 30 % | 55 % |
| Expert | 0.15 s | ±0.05 | 96 % | 60 % | 80 % |
| Apex | 0.07 s | ±0.03 | 100 % | 85 % | 95 % |

Difficulty never multiplies top speed beyond player physics limits — margins only trim
the same physical envelope.

## Rubber-banding

Configured 0–1 in rules. Implemented as a small top-speed margin for AI behind the
leader, capped at ±6 %, disabled entirely in Time Attack and clamped in ranked LAN play.
Telemetry prints when dev flags are on.

## Item strategy

AI evaluates: leading vs trailing, threat proximity (shields/phase), straight-line boost
windows (Flash Fuel), rear-deploy decisions (mines when leading), catch-up usage
(Overdrive when far back). Skill scales decision quality and timing noise.

## Wrong-facing recovery

If heading opposes the track tangent >1 s at low speed the AI performs an explicit
turn-around routine instead of feeding input noise into physics.
