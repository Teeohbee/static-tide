# Static Tide

A small, cosy cyberpunk salvage game for SteamOS in Godot 4.8 (GDScript, Forward+). Read `README.md` first.

The game is Home (`home/`), Washline and hauling (`night/`), and the trip between them (ADR 0019).

World and art direction: `world_v2/` builds and draws the world (see WORLD_V2.md). reference/ward/ is the source of truth for
how it is drawn; its colours, props and people follow docs/style-guide.md and ADRs 0012 and 0013.

## Working rules

- **Original work only.** Genre references are fine; names, characters, story and art are our own.
- **Sound is made in code**: rain and music in `core/ambience.gd`, sound effects in `core/sound_kit.gd`. CC0 assets
  are fine (Toby, 2026-12-13); keep each pack's licence beside it. The three fonts in `ui/fonts/` are OFL.
- **Sound effects are named cues**: play them with `Audio.play_cue("name")` (`core/audio.gd`), never a player of
  your own. Add a cue to `Audio.CUES`; footsteps, the engine and the water hook in by themselves.
- **Rumble is named cues too**: `Haptics.play("name")` or `Haptics.hold("name", amount)` each frame for a
  continuous one (`core/haptics.gd`), never `Input.start_joy_vibration`. Add a cue to `Haptics.CUES`.
- **Controller first.** Every action has a gamepad binding (Steam Deck / Steam Machine), and UI is driven by
  `move_*`, `act` and `back`, never the mouse. Keyboard bindings mirror them.
- **Rules live in nodeless classes** (`HaulNight`, `SteerHaul`, `Upgrades`, `GameState`) so tests can play them.
  Home (a `world/zone.gd`), `NightOut` and UI only draw and route input.
- **Finds and prices are data**: `data/salvage.json`, `data/treasures.json`, `data/upgrades.json`. After changing one, keep
  `tests/run.sh slow` green: it plays whole games.
- **Green means** `tests/run.sh` passes.
- **Look checks:** `tools/home_shots.tscn`, `tools/haul_shots.tscn` and `tools/find_shots.tscn` save stills. They need a real
  display, or a virtual one.
- **Deck budget:** the Deck preset holds 40 fps average and 33 fps 1% low at 800p (`tools/perf_probe.tscn`). A PR
  that adds per-frame cost runs the probe on main and on the branch and puts both numbers in its body.
- **Dev notes** (F1, `tools/dev_notes/`) never ship: the export excludes the folder, so game code loads it by path under
  `OS.has_feature("editor")` and never names its classes. `/devnotes` works through the notes.
- **Releases** are `v*` tags; CI publishes the Linux build. Ask before tagging.
- **UI style** lives in `ui/ui_kit.gd`: bone-white type on near black, one hot red (alerts and rewards only), amber and teal for light;
  hard cut-corner panels (`CutPanelStyle`), never rounded. DISPLAY for titles, BODY to read, MONO for numbers.
  `ScreenFx` is the film filter and the cuts between moments. Keep the 3D world out of `ui/`.
