# Static Tide

A small, cosy cyberpunk salvage game for SteamOS in Godot 4.8 (GDScript, Forward+). Read `README.md` first, then `docs/development.md` for the tools and where things are.

The game is Home (`home/`), Washline and hauling (`night/`), and the trip between them (ADR 0019).

World and art direction: `world_v2/` builds and draws the world (see WORLD_V2.md). reference/ward/ is the source of truth for
how it is drawn; its colours, props and people follow docs/style-guide.md and ADRs 0012 and 0013.

## Working rules

- **Original work only.** Genre references are fine; names, characters, story and art are our own.
- **Sound is our own**: made in code (`core/ambience.gd`, `core/sound_kit.gd`) or finished OGG files in `audio/`, never
  MP3 (ADR 0020). CC0 and MIT sources are fine; credit each file in `audio/CREDITS.md`. The three fonts in `ui/fonts/` are OFL.
- **Sound effects are named cues**: play them with `Audio.play_cue("name")` (`core/audio.gd`), never a player of
  your own. Add a cue to `Audio.CUES` (`"from"` for one side) and what shows it to `tools/evaluate/cues.gd`;
  footsteps, the engine and the water hook in by themselves. A loop is held with
  `Audio.hold_cue("name", amount, pitch)` each frame it should last. `night/haul_sound.gd` decides what a haul plays.
- **Music is pieces**: `Music.play("name")` (`core/music.gd`) plays one at a time. Add a piece to `Music.PIECES`.
  `night/night_music.gd` decides what the night plays and `home/home_music.gd` what Home does.
- **Rumble is named cues too**: `Haptics.play("name")` or `Haptics.hold("name", amount)` each frame for a
  continuous one (`core/haptics.gd`), never `Input.start_joy_vibration`. Add a cue to `Haptics.CUES`.
- **Controller first.** Every action has a gamepad binding (Steam Deck / Steam Machine), and UI is driven by
  `move_*`, `act` and `back`, never the mouse. Keyboard bindings mirror them.
- **Rules live in nodeless classes** (`HaulNight`, `SteerHaul`, `Upgrades`, `Treasures`) so tests can play them.
  Home (`home/home.gd`, a `world/zone.gd`), the night (`night/night_out.gd`) and UI only draw and route input.
- **Finds, gear and talk are data** in `data/`. After changing salvage, upgrades or the lifting maths (`night/steer_haul.gd`),
  keep `tests/run.sh slow` green: `SteerPlayer` plays the lifts and the prices there.
- **Green means** `tests/run.sh` passes. A new worktree needs `tools/setup.sh` first.
- **Look checks:** the shot tools in `tools/` save stills: `home_shots`, `haul_shots` (films too), `find_shots`, `tug_shots` and
  `figure_lineup`. Usage is at the top of each `.gd`. Always run them, and `perf_probe`, through `tools/render.sh <tool> --out=<folder>`;
  a new tool saves with `Shots.take()` and ends with `Shots.finish()`. In a cloud container use
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run ...`; it's slow. `/look-loop` improves a look in rounds.
- **Deck budget:** the Deck preset holds 40 fps average and 33 fps 1% low at 800p (`tools/perf_probe.tscn`). A PR
  that adds per-frame cost runs the probe on main and on the branch and puts both numbers in its body.
- **Dev notes** (F1, `tools/dev_notes/`) never ship: the export excludes the folder, so game code loads it by path under
  `OS.has_feature("editor")` and never names its classes. `/devnotes` works through the notes.
- **Releases** are `v*` tags; CI publishes the Linux build. Ask before tagging.
- **UI style** lives in `ui/ui_kit.gd`: bone-white type on near black, one hot red (alerts and rewards only), amber and teal for light;
  hard cut-corner panels (`CutPanelStyle`), never rounded. DISPLAY for titles, BODY to read, MONO for numbers.
  `ScreenFx` is the film filter and the cuts between moments. Keep the 3D world out of `ui/`.
