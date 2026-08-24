# ACCESSIBILITY.md — Turbo Trails

Accessibility is a launch requirement. Every item below is implemented and reachable
from **Settings → Accessibility** or the first-run setup screen.

## Input
- Full remapping of every gameplay action (keyboard + controller), persisted per install.
- Keyboard-only and controller-only menu navigation with visible focus outline.
- Controller hot-plug at any time; device assignment screen for local multiplayer.
- Adjustable dead zones (0–0.5) and trigger thresholds.
- Auto-accelerate; brake assist; steering-assist strength slider (0–100%).
- Recovery assist (automatic rescue when stuck/off-track).
- One-button drift option.
- Vibration intensity 0–100%.

## Visual
- UI scale 75–150%, safe-area margins, simplified HUD, minimap toggle.
- Graphics presets (low/medium/high) plus individual shadow/MSAA/particle controls.
- Reduced-motion bundle (one click): disables camera shake, speed lines, confetti,
  impact zoom and slows hazard telegraphs.
- Camera shake 0–100%; FOV 55–100°; horizon-lock toggle; motion-blur off by default;
  speed-line toggle; flash-reduction mode (slower hazard pulses).
- High-contrast interface theme; colour-vision presets (deuteranopia/protanopia/tritanopia).
- No critical state is conveyed by colour alone: drift tiers show text (`SPARK/SURGE/
  OVERCHARGE`), items are named in slots, wrong-way uses a text banner + sound + haptic.

## Audio
- Independent volumes: master, music, SFX, UI, ambience, engine.
- Mono-audio option (all generated streams re-render mono).
- Dynamic-range compression preset for quiet environments.
- Visual equivalents for critical audio cues (countdown numbers, drift tier text,
  elimination banners); optional threat-direction indicator.

## Difficulty & fairness
- Individual assists rather than one “easy mode”; AI difficulty (Relaxed→Apex) and
  rubber-banding are separate settings; hazards can be disabled in custom races.
- Licence challenges can be retried instantly; no progression penalty for using assists.

## Photosensitivity defaults
- Countdown uses solid colour steps, no strobing; hazard warnings pulse slowly by default
  (faster only if the player opts out of flash-reduction); lightning is distant ambience.
