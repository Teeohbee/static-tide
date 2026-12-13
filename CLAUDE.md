# Static Tide

A cosy cyberpunk fishing RPG for SteamOS in Godot 4.7.1 (GDScript, Forward+). Read `README.md` first.

## Working rules

- **Original work only.** Genre references are fine; names, characters, story and art are our own.
- **Most things are made in code**: meshes from primitives in `world/ward_builder.gd` and `world/district_kit.gd`,
  shaders in `world/look/`, sound in `core/ambience.gd`. CC0 assets are fine (Toby, 2026-12-13), like the Kenney
  kits in `assets/kenney/`; keep each pack's licence beside it. The three fonts in `ui/fonts/` are OFL.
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
- **UI style** lives in `ui/ui_kit.gd`: bone-white type on near black, one hot red, amber and teal for light;
  hard cut-corner panels (`CutPanelStyle`), never rounded. DISPLAY for titles, BODY to read, MONO for numbers.
  `ScreenFx` is the film filter and the cuts between moments. Keep the 3D world out of `ui/`.
