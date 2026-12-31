# Development

How to run the tools, and where the code is. Setting up and testing are in [the README](../README.md#development).

## Dev notes

In a game run from source, F1 (fn+F1 on a Mac) holds the game, takes its picture and asks what's wrong. Enter
sends, Escape cancels. The note lands in `.devnotes/`, which isn't committed; `/devnotes` in Claude Code, in the same checkout,
fixes each new one in its own commit. Exported builds leave it out (`tools/dev_notes/`).

## Stills and films

Stills, films and frame times need a display, and all go through `tools/render.sh`. It waits its turn (one render at a time on
this machine), checks everything compiles, imports, opens a window behind the others with a throwaway `HOME`, and stops it if it takes too
long. Then it checks each still is the right size, not blank and not a repeat, and lists each view's triangles and draw calls in `views.csv`.
Each tool's own arguments are at the top of its `.gd`.

    tools/render.sh home_shots --out=/tmp/home [--only=title,walk,talk,menus,keepsakes,signs,lighting,open]
    tools/render.sh find_shots --out=/tmp/finds --fps=30 [--only=treasures|salvage]   # each find on the sonar and on the line
    tools/render.sh haul_shots --out=/tmp/night [--takes=2]                           # a night out hauling, played by a simulated pad
    tools/render.sh haul_shots --out=/tmp/views --spots [--weather=clear]             # 36 views, the same every time: see below
    tools/render.sh haul_shots --out=/tmp/film --film [--weather=clear]               # a slow sail to Washline: film.mp4 and sheet.jpg (needs ffmpeg)

`--spots` stands at the buoy, 300 m out and Washline looking north and west, then looks back at the buoy from 100, 300 and 500 m with its
lamp lit and dark, each at dusk, night and dawn.

## Frame time

A scripted tour (Home on a downpour night, then a night out hauling) on the Deck preset at 800p, writing
`frames.csv`, `summary.csv` (with triangles, and the CPU's and GPU's time a frame) and a still per leg.

    tools/render.sh perf_probe --out=/tmp/perf [--quality=high] [--seconds=15]

## Evaluating the game

Simulated players at four skills play whole games on the pad, two more press anything, and every screen is
checked for words too faint, too small, too long or gone too soon. The report holds it all to its limits (`tools/evaluate/`). It can't
say whether anybody enjoys it. Two small windows open in the background to photograph the screens; those with a fault are kept as `bad-*.png`, marked.

    tools/evaluate.sh          # some minutes; writes reports/evaluation/<when>/report.md and compares it with the last one
    tools/evaluate.sh quick    # three nights each, about a minute
    tools/evaluate.sh screen   # only the screens, under a minute
    tools/evaluate.sh --newcomer            # can somebody new follow it? Five players who see only stills
    tools/evaluate.sh --newcomer --hidden   # the same with hints and prompts hidden, to check they're what's being measured

The newcomers are Claude with no tools, in an empty folder, sent one still at a time while the game holds (`tools/evaluate/held_game.gd`,
`newcomer.py`). They use your Claude allowance, so they only run when asked for. A practised simulated player works the winch for them. `RUNS`,
`TURNS` and `MODEL` change how many play, how many stills each gets (150) and which Claude it is. What each one thought is in `newcomer-<n>.md`.
A fail means a lot and a pass means little: it reads every word and already knows how games work.

## Releases

Push a `v*` tag. CI runs the lint and the fast tests, exports `StaticTide.x86_64`, `StaticTide.exe` and
`StaticTide-macOS.zip`, starts each one, and publishes them all in a GitHub Release. The Steam Machine's launcher picks up the Linux one (`steam/game.conf`).

## Where things are

| Folder | What |
|---|---|
| `core/` | `GameState` (everything saved, as save version 4: an older save isn't loaded, and New game copies it to `save_old.json` first), `Calendar` (seasons and weather), `Upgrades` (what's sold and what it does), `Treasures` (what neighbours lost), `Ambience` (rain, thunder and the city hum, made in code), `Audio` (sound effects as named cues), `Music` (finished music, one piece at a time), `Haptics` (rumble as named cues, scaled by the Rumble setting), `Lifecycle` (the breadcrumb log in `user://lifecycle.log`: start and version, heartbeat, stalls and every step of shutdown, for chasing hangs), `DisplayScaling` (3D drawn at no more than 1440 lines and FSR-scaled above that, so a 4K TV costs no more than 1440p) |
| `data/upgrades.json` | Everything for the tug that Hex and the kiosk sell: costs, stats, and what's said when you buy |
| `audio/` | Finished sounds, with their credits and licences: the tug's three engines and the water along her hull, which `TugSound` in `core/` mixes by speed and throttle, everything you hear on a haul, which `HaulSound` in `night/` picks, what guides you: gap ticks (`GapSound`), still water (`StillSound`) and the buoy's bell (`BuoySound`), and the music, which `HomeMusic` in `home/` and `NightMusic` in `night/` pick. `tools/audio/` makes them |
| `night/` | A night out hauling, as its own scene: `NightOut` runs it. `HaulNight` (the night's rules), `SteerHaul` (one lift), `HaulPlaces` and `NightMap` have no nodes; `NightSea` is the swell the tug rides and `NightGusts` what shoves her sideways, with their twins in `night_sea.glslinc`; `NightDeal` picks what lies out there tonight; things and the map are in `data/salvage.json` (what they weigh) and `data/salvage_looks.json` (how they and the lost things look, drawn by `SalvageLook`, with weed and barnacles from `SeaGrowth`), and `data/night_map.json`; the lights to steer for over the drowned ward are in `NightLandmarks`, with `DrownedStreet`, `TempleTop` and `LeftToRot` (Washline's roofs), and what neighbours lost in `data/treasures.json` (`core/treasures.gd`). Home hands over at dusk and takes back in the morning with `SceneSwap` |
| `world_v2/` | How the world is built and drawn: `kit/` makes shapes and the city, which is baked into `parts/`; `look/` draws ink, water, light and weather. [`WORLD_V2.md`](../WORLD_V2.md) has the decisions and how to rebuild it |
| `home/` | Home: `home.gd` runs it, `rooftop_plan.gd` says where everything is, `rooftop_decks.gd` where you can walk, `rooftop_kit.gd` draws it with the ward's kit, `home_mix.gd` says what each returned thing and lit sign adds to the music, `home_talk.gd` says what people say, from `data/talk.json`, `keepsakes.gd` draws what's been returned, `roof_signs.gd` the mended signs, and `home_signs_mode.gd` watches them light |
| `world/` | `zone.gd`, what a place you live in is made of (menus, talk, sleep, the hour and the weather), with `menus/` (one object per menu) and `modes/` (one controller per mode). `camera_rig.gd` moves the camera; `HomeCamera` and `NightCamera` say where to. The tug, walking, and the people |
| `world/look/` | Shaders for the wake and the water; `ProcMesh`, which builds and merges meshes |
| `assets/kenney/` | Steam Deck input glyphs (CC0) |
| `ui/` | HUD, dialogue, menus and the title; `InputGlyphs` (pad or keyboard: Steam Deck glyphs or keycaps in `PromptBar`, and the cursor hides on a pad); the fonts, with their licences |
| `tests/fast/`, `tests/slow/` | gdUnit4 suites; the slow ones play whole nights and games |
