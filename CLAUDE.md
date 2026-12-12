# Static Tide

A cosy cyberpunk fishing RPG for SteamOS in Godot 4.7.1 (GDScript, Forward+). Read `README.md` first.

## Working rules

- **Original work only.** Genre references are fine; names, characters, story and art are our own.
- **Everything is made in code**: meshes from primitives in `world/ward_builder.gd`, shaders in `world/shaders/`,
  sound in `core/ambience.gd`. No imported art or audio without asking.
- **Controller first.** Every action has a gamepad binding (Steam Deck / Steam Machine), and UI is driven by
  `move_*`, `act` and `back`, never the mouse. Keyboard bindings mirror them.
- **Rules live in nodeless classes** (`FishingSession`, `FishDb`, `Story`, `GameState`) so tests can play them.
  The ward and UI only draw and route input.
- **Fish and shards are data** in `data/fish.json`. After changing strength, heavy or the reel maths, run
  `tools/reel_balance.gd` and keep `tests/fast/test_fishing_session.gd` green.
- **Green means** `tests/run.sh` passes.
- **Look checks:** `tools/screenshot.tscn` saves stills under a virtual display. In a cloud container use
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run ...`; it's slow (about three minutes).
- **Releases** are `v*` tags; CI publishes the Linux build. Ask before tagging.
