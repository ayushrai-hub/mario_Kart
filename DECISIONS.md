# DECISIONS — key technical choices & rationale

1. **CharacterBody3D over VehicleBody3D** — arcade predictability: direct control over
   grip curves, drift slip, wall-drive and rail states without raycast-wheel tuning.
2. **Data-defined tracks, procedural geometry** — one builder serves twelve authored
   layouts; validation and simulation run headless in CI without art dependencies.
3. **Parallel-transport frames** instead of Frenet frames — avoids sudden frame flips on
   inflection points; loop seam is blended explicitly.
4. **Sweep-band checkpoint detection** over trigger volumes — cheap, network-friendly
   (host-authoritative), robust to frame drops; anti-shortcut via ordered sequence +
   branch registry rather than physics walls everywhere.
5. **RouteProbe driver for CI** — physics-AI quality varies while tuning; deterministic
   kinematic completion proves track/rules integrity independent of AI skill.
6. **Runtime audio synthesis** — zero binary assets, tiny repo, mono downmix and dynamic
   range become trivial; a Python mirror regenerates WAVs for provenance.
7. **Autoload singletons with plain-class cores** — managers are thin autoload wrappers so
   tests instantiate logic directly under `--script` where autoloads don't exist.
8. **Host-authoritative networking** — simplest correct model for LAN scale; snapshots at
   15 Hz with input upload keeps bandwidth ~30 kB/s/player ceiling.
9. **No comments policy** — code is meant to be read alongside docs/; names carry intent.
10. **Godot 4.7.2 pinned** — matches required engine version; export templates documented.
