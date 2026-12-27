# Static Tide

A small, cosy cyberpunk salvage game for SteamOS in Godot 4.8 (GDScript, Forward+). Read `README.md` first.

World and art direction: the world lives in world_v2/ (see WORLD_V2.md). The game opens at Home (`home/`, ADR 0016);
the ward in `world/` and the old fishing, jobs and story are out of the game (ADR 0019), and deleted only when Toby says so. reference/ward/ is the
source of truth for how it is built and drawn; its colours, props and people follow docs/style-guide.md and ADRs 0012 and 0013. Don't use the old environment, assets or docs/archive/ as a guide.

## Working rules

- **Original work only.** Genre references are fine; names, characters, story and art are our own.
- **Sound is made in code**: rain and music in `core/ambience.gd`, sound effects in `core/sound_kit.gd`. CC0 assets
  are fine (Toby, 2026-12-13); keep each pack's licence beside it. The three fonts in `ui/fonts/` are OFL.
- **Sound effects are named cues**: play them with `Audio.play_cue("name")` (`core/audio.gd`), never a player of
  your own. Add a cue to `Audio.CUES`; footsteps, the engine and the water hook in by themselves, and the fishing
  mode feeds the winch.
- **Rumble is named cues too**: `Haptics.play("name")` or `Haptics.hold("name", amount)` each frame for a
  continuous one (`core/haptics.gd`), never `Input.start_joy_vibration`. Add a cue to `Haptics.CUES`.
- **Controller first.** Every action has a gamepad binding (Steam Deck / Steam Machine), and UI is driven by
  `move_*`, `act` and `back`, never the mouse. Keyboard bindings mirror them.
- **Rules live in nodeless classes** (`FishingSession`, `FishDb`, `Story`, `GameState`) so tests can play them.
  The zones (`world/zone.gd`: Home and the ward) and UI only draw and route input.
- **Fish and shards are data**: fish in `data/fish.json`, shards in `data/dive_sites.json`. After changing strength, heavy, a `fight` block or the reel
  maths, run `tools/reel_balance.gd` and keep `tests/fast/test_fishing_session.gd` and `tests/run.sh slow` (the
  D3 landing targets, played by `ReelPlayer`) green.
- **Green means** `tests/run.sh` passes.
- **Look checks:** `tools/screenshot.tscn` saves stills under a virtual display. In a cloud container use
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run ...`; it's slow (about three minutes).
- **Deck budget:** the Deck preset holds 40 fps average and 33 fps 1% low at 800p (`tools/perf_probe.tscn`). A PR
  that adds per-frame cost runs the probe on main and on the branch and puts both numbers in its body.
- **Dev notes** (F1, `tools/dev_notes/`) never ship: the export excludes the folder, so game code loads it by path under
  `OS.has_feature("editor")` and never names its classes. `/devnotes` works through the notes.
- **Releases** are `v*` tags; CI publishes the Linux build. Ask before tagging.
- **Prototypes play on the Deck and Steam Machine** from the start screen (ADR 0014), and are never merged. To make one playable:
  - Name the branch `proto/<name>` (lower case, digits and hyphens) and start it from a `main` that has the start screen.
  - In its `project.godot`, set `run/main_scene` to the prototype's own scene and `config/name` to `Static Tide - <Name>`, which
    is its title in the list and keeps its saves apart. It must start with no command-line arguments.
  - In its `export_presets.cfg`, add any data it reads to `include_filter` (such as `lookdev/*.json`).
  - It must be playable on a pad alone, and `pause` (Menu) must quit it, which goes back to the start screen.
  - Push. CI tests it and publishes the `proto-<name>` prerelease, which the launcher picks up. When it's finished, ask before
    deleting it: `gh release delete proto-<name> --cleanup-tag`.
- **UI style** lives in `ui/ui_kit.gd`: bone-white type on near black, one hot red (alerts and rewards only), amber and teal for light;
  hard cut-corner panels (`CutPanelStyle`), never rounded. DISPLAY for titles, BODY to read, MONO for numbers.
  `ScreenFx` is the film filter and the cuts between moments. Keep the 3D world out of `ui/`.
