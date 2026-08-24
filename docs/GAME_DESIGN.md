# GAME_DESIGN — Turbo Trails

## Pillars
1. **Readable speed** — clean road contrast, restrained particles, telegraphed hazards.
2. **Fair chaos** — items help trailing players without invalidating good driving.
3. **Mastery loop** — drift tiers (Spark→Surge→Overcharge), start-boost timing window,
   ramp tricks with landing boosts, slipstream, shortcuts that cost risk.
4. **Friends first** — split screen and LAN are first-class; rules are customisable.

## Racers (original cast)
| Racer | Archetype | Identity stats emphasised |
|---|---|---|
| Pip | light courier bot | handling, aerial |
| Kest | wind-suit pilot | aerial |
| Lyra | celestial mechanic | balance |
| Rook | scrapyard engineer | recovery |
| Sable | nocturnal navigator | drift control |
| Bramble | moss guardian | weight/grip |
| Morrow | stone sentinel | impact resistance |
| Tundra | polar automaton | off-road |

Stat budget: each racer totals 32–40 across six axes with caps ≤9 — no dominant pick.
Chassis follow a 46±2 budget across eight axes split into light/balanced/heavy classes;
engines/tyres/spoilers/fronts are strict side-grades (+x/−y).

## Speed classes
Rookie ≈28–32 m/s, Sport ≈32–37 m/s, Hyper ≈37–43 m/s top speeds; ~80 % top speed in
4–6 s depending on build; steering authority falls with speed on a curve.

## Drift model
Hop initiates drift while steering ≥25 % at speed >35 % top. Energy accrues from
steering-quality × speed ratio × stability. Tier thresholds: Spark 0.85 s-equivalent,
Surge 2.0, Overcharge 3.6. Release grants boost {0.8 s/+18 %, 1.3 s/+26 %, 2.0 s/+36 %}.
Stationary hopping builds nothing (speed gate). Collisions drop drift state.

## Items (all original)
Flash Fuel, Pulse Guard, Vector Mine, Ricochet Disc, Seeker Wisp, Gravity Well,
Grapple Spark, Phase Shift, Drift Battery, Wind Burst, Anchor Field, Overdrive Core.
Distribution is data-driven position buckets (leader/front/mid/back) normalised to 1.0;
repeat-item probability reduced 65 %; Overdrive Core only appears outside the leader
bucket. Debug table available via validator/tests (`ItemDB.distribution_valid`).

## Tours & scoring
Three tours × four tracks. Points [15,12,10,9,8,7,6,5,4,3,2,1]. Tie-break: wins then
best final finish. Medal thresholds per tour in `TrackLibrary.tours()`.

## Progression
Driver XP → level; cosmetic tokens buy cosmetics; achievements (12) grant badges.
No paid currency, no loot boxes, no online requirement. Dev flag `++ --unlock-all`
unlocks everything locally for testing.
