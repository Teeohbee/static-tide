# Static Tide

A small, cosy cyberpunk salvage game. Home is a rooftop above the flood in the Saltlight Ward, where it hardly ever stops
raining: Auntie Rui's bar, Hex's workshop, a few neighbours, and your tug moored at the edge. Take the tug out at night to haul
up what the water kept.

It is being finished as a small game (ADR 0019). The fishing, dives, jobs and story it used to have are still in the repo, but
nothing in the game leads to them, and they will be deleted.
The sound and music are made in code. Built with Godot 4.8 for SteamOS (controller first).

## Controls

| | Controller | Keyboard |
|---|---|---|
| Walk | Left stick or D-pad | WASD or arrow keys |
| Jog | Hold RT or R1 | Hold Shift |
| Look round | Right stick | Q / E, Page Up / Page Down |
| First person (on foot, standing still) | Press the right stick in | F |
| Talk / choose | A | Space or Enter |
| Pick the next thing in reach | LB (L1) | C |
| Back | B | Backspace or B |
| Pause | Menu (Start) | Escape |
| Steer the tug | Left stick or D-pad, left and right | A / D or left / right |
| Throttle / astern | RT / LT | W / S or up / down |
| Sweep the lamp | Right stick | Q / E |
| Lower the hook, then lift | Hold A (or press it on and off: Settings, Controls, Winch) | Hold Space |
| Fill the screen with the sonar | LB (L1) | C |

## How it plays

- **Home.** On foot only. Talk to six neighbours, sell your haul to Hex and buy work on the tug, climb to the garden for the view. The clock doesn't
  run. At the edge, your tug's menu has the sea and a rest. The Junk and Joy kiosk sells things for her deck, and a drone drops each one into place when you step away.
- **Out hauling.** Head out from the tug at any hour and it's dusk. Sail out, sweep the lamp with the right stick and look for
  still water; stop over it and press A. On the deck sonar, the stick moves the hook, holding A lifts, and the stick steers the load through
  the gaps; LB fills the screen with it. Knocks cost some of its worth. There are 40 kinds, and the ones you haven't had yet come first. Two of the night's eight finds are things the neighbours lost: they can't be damaged or sold, and what you miss comes up another night. When the hold's full (four things, to start with) or you've had enough, make for the flashing buoy, stop by it, and you wake at
  Home with them on the tug's deck. Hex buys salvage, and unsold finds wait there. Talk to whoever lost something to give it back, and it stays beside them on the roof. At Home Hex sells a faster engine, a hold for five and then six, a quicker winch that's kinder to knocks, and a lamp that reaches further and then glints in pink stars over anything that isn't salvage. Hex mends neon signs for nothing. Leave Hex's counter after a sale or a sign and dusk falls, with the camera on each new sign as it lights. Clear days leave the sea calm. Leaving partway puts you back at dusk with nothing.

### In the ward (not in the game, to be deleted)

- **The barge.** You steer from the tiller in the stern. The stick is the rudder, left and right; RT opens the
  throttle and LT runs the motor astern, slowly. The barge carries its way, turns tighter at speed, and still comes
  round at a standstill. To fish, you take the rod up to the bow.
- **Spots.** The Neon Canal, the Market Dock, the Storm Drain, the Sunken Arcade, the Floodgate and the Estuary
  Light. Fish break the surface as you come near, more often when something is in that isn't always there. Each spot
  has its own fish, and some only bite by day or at night. The clock runs through the day and holds at dusk until you moor at a fishing spot for the night; resting by day skips to dusk, and sleeping after the night (or skipping it) brings the next morning.
- **The night.** Three hauls at the site you moored at, on the terminal's SIGNAL TRACE: hold A to haul, let go on amber.
  A clean haul lands a record whole, a messy one blacks out some of its words. The words fill the blanks on a job's
  BOARD, RELAY brings the calls, and the ship log keeps the jobs and records.
- **The reel.** Reeling raises line tension, far faster while the fish runs if you don't push the stick against it.
  Each kind fights its own way (darters, sulkers, jumpers, glitchy ones that flip mid-run) and every run is
  told a beat early: the chevrons flicker by the float. Let go before the arc reaches the red line; reel while it
  rests and it tires, and comes in fast. Let go too long and it slips away. Easy reel (settings) never snaps.
- **Heavy fish** (Cablejaw Pike, Rustback Catfish, Rivet Sturgeon, Old Halcyon) snap the starter reel. Rui sells the carbon-weave reel for
  250 credits.
- **Ashore.** Tie the barge up at a mooring (Fuel Landing, The Lookout or Raft Garden)
  and walk the quays. Go into Auntie Rui's shop, talk to Rui (at her stall until night, then at her counter), Hex at her workshop, and the locals who stop for a word on the way. Walk back to the
  gangplank to board.
- **Upgrades** (`data/upgrades.json`). Rui's stall sells reels, rods and coolers; Hex's workshop does the engine,
  sonar, winch, relay mast and aquarium tank; the cabin menu (X) orders decor by drone. Each shows on the barge.
  - Reel: line strength and wind speed (three tiers). Rod: longer to hook a bite, and bites come sooner.
  - Cooler: how many fish you carry (10, 16, 26). A full cooler lets the catch go, though it still goes in the log.
  - Engine: top speed and acceleration, and which sites it can hold a night at (the Floodgate and the Estuary Light
    need better than the starter). Winch: how deep a record you can haul. Relay mast: calls from past the seawall.
  - Sonar: names the fish on the line, then what's biting at a spot.
  - Aquarium tank: move fish in from the cooler to watch, or let them go.
  - Decor: lanterns, planters, a deck chair, a neon koi, a radio, wind chimes and a roof hammock. Each adds
    comfort, and a cosy cabin makes bites come sooner (up to 22%).
- **The finale** is a job. Once the earlier jobs are told, Hex offers job 7: TIDEWARDEN's logs of the night of
  the surge, at the canal, the drain and the Floodgate. Tell it, then tell Rui. After the ending the seawall rings
  over the relay, if the barge has a relay mast, with job 8, at the arcade, the Floodgate and the Estuary Light.

- **Seasons and weather.** The year is four seasons of seven days (Bloom Rain, Typhoon, Smog Season, Sleet),
  and every day has its own weather: drizzle, downpour, sea fog, a neon storm, a clear sky or an amber one. Some fish only come in one season
  or one kind of weather; downpours and storms make fish bite sooner. The last day of each season is Lantern Night,
  when Rui pays a quarter more.
- **Bait.** Gutter worms are free. Rui sells neon shrimp (big fish, bigger sizes), ghost roe (rare fish) and the
  Spark Lure (glitchy fish, never used up). Switch bait with left and right before you cast.
- **Quality and records.** Every fish gets up to three stars from its size, and stars add to its price. Beating
  your best weight for a kind stamps a NEW RECORD on the catch.
- **Gear does the work.** A better rod gives longer to hook, a better reel a calmer line, and a colder cooler keeps
  the catch fresh so Rui pays more. The pause menu has your friendships and the settings (volumes, quality, frame cap,
  the terminal's CRT, rumble, hold or toggle reeling, buttons and keys, text size and speed, screen
  effects, invert Y, easy reel, brisk walk, spot outlines).
- **Friendship.** Give Rui or Hex one fish a day from your cooler. Each has fish they love and like. Hearts unlock
  bait, credits and lines only friends hear; Rui gives a family discount on bait from the first heart.

The game saves after every catch, sale and conversation, to `user://save.json`
(`~/.local/share/godot/app_userdata/Static Tide/` on Linux).

## Development

Where the game is heading: [docs/spec.md](docs/spec.md). Its words: [docs/GLOSSARY.md](docs/GLOSSARY.md). Its story, spoilers and all: [docs/lore.md](docs/lore.md).
Decisions and why: [docs/adr/](docs/adr/).

    godot --headless -s plug.gd install     # installs gdUnit4 (gd-plug exits 255 even when it works)
    godot --headless --import              # builds the script class and asset caches
    tests/lint.sh                           # compile all tracked project scripts with GDScript lint rules
    tests/run.sh                            # all tests, headless
    godot --headless --path . -s res://tools/reel_balance.gd    # how hard each fish is to land
    godot --headless --path . -s res://tools/campaign_balance.gd    # whole campaigns by the rules: nights to finish, nights wasted
    godot --headless --path . res://tools/ward_audit.tscn    # the ward checked for floaters, gaps, tight water and crowded prompts
    godot --headless --fixed-fps 60 --path . res://tools/ward_campaign.tscn -- --skip=13    # the campaign played through the ward with pressed buttons, here from night 14; about a minute for all of it

Dev notes: in a game run from source, F1 (fn+F1 on a Mac) holds the game, takes its picture and asks what's wrong. Enter
sends, Escape cancels. The note lands in `.devnotes/`, which isn't committed; `/devnotes` in Claude Code, in the same checkout,
fixes each new one in its own commit. Exported builds leave it out (`tools/dev_notes/`).

Stills of Home, on a real display:

    godot --path . --resolution 1280x800 res://tools/home_shots.tscn -- --out=/tmp/home [--only=title,walk,talk,menus,keepsakes,signs,lighting,open]

Screenshots of the ward without a controller (uses a virtual display; needs a Vulkan driver):

    xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21
    xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --set=foot   # just the on-foot shots
    tools/review_shots.sh /tmp/shots   # the look review's night, day and on-foot sets, pad glyphs, for before/after

    godot --path . --resolution 1280x800 --fixed-fps 30 res://tools/find_shots.tscn -- --out=/tmp/finds [--only=treasures|salvage]   # each find on the sonar and on the line
    godot --path . --fixed-fps 60 res://tools/haul_shots.tscn -- --out=/tmp/night --takes=2   # a night out hauling, played by a simulated pad

Frame time: a scripted tour (Home on a downpour night, then a night out hauling; `--place=ward` tours the ward instead) on the Deck preset at 800p, writing
`frames.csv`, `summary.csv` and a still per leg. Needs a real display, not `--headless`; on macOS `open -g -n -W -a
Godot --args ...` keeps it out of the way.

    godot --windowed --resolution 1280x800 --path . res://tools/perf_probe.tscn -- --out=/tmp/perf [--quality=high] [--seconds=15]

How the slice measures up: simulated players at four skills play whole games on the pad, two more press anything, and every screen is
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

Releases: push a `v*` tag. CI runs the lint and the fast tests, exports `StaticTide.x86_64` and publishes a GitHub Release, which
the Steam Machine's launcher picks up (`steam/game.conf`).

Prototypes: a push to a `proto/<name>` branch publishes a `proto-<name>` prerelease, played from the start screen (`start/`, ADR 0014).

## Where things are

| Folder | What |
|---|---|
| `core/` | `GameState` (everything saved, as save version 4: an older save isn't loaded, and New game copies it to `save_old.json` first), `FishDb` (which fish bite where), `Calendar` (seasons and weather), `Bait`, `Locals` (friendship and gifts), `Upgrades` (gear, barge and decor rules), `ShipLog` (what the log's jobs and records pages and the HUD's lead say, worked out from the save), `Ambience` (rain, chimes and the ambient synth score, made in code), `Haptics` (rumble as named cues, scaled by the Rumble setting), `Score` (the music's chords and synth voices), `Lifecycle` (the breadcrumb log in `user://lifecycle.log`: start and version, heartbeat, stalls and every step of shutdown, for chasing hangs), `DisplayScaling` (3D drawn at no more than 1440 lines and FSR-scaled above that, so a 4K TV costs no more than 1440p) |
| `data/fish.json` | Every fish |
| `data/upgrades.json` | Every upgrade tier and piece of decor: costs, stats, and what Rui and Hex say when you buy |
| `fishing/` | `FishingSession`: the rules of one cast, with no nodes, so tests can play it |
| `dive/` | `DiveSession`: one night's dive at one site, a state machine over its hauls (which record comes up, the pity rule, clean/messy/snap landings, what stays redacted); `HaulSim`: the rules of one haul by night (load, hits, snap), with no nodes; its dials are in `data/haul_dials.json`, and `tools/haul_balance.gd` prints how simulated players fare. Each site's records are in `data/dive_sites.json` |
| `night/` | A night out hauling, as its own scene: `NightOut` runs it. `HaulNight` (the night's rules), `SteerHaul` (one lift), `HaulPlaces` and `NightMap` have no nodes; `NightSea` is the swell the tug rides, with its twin in `night_sea.glslinc`; `NightDeal` picks what lies out there tonight; things and the map are in `data/salvage.json` (what they weigh) and `data/salvage_looks.json` (how they and the lost things look, drawn by `SalvageLook`, with weed and barnacles from `SeaGrowth`), and `data/night_map.json`; the lights to steer for over the drowned ward are in `NightLandmarks`, with `DrownedStreet`, `TempleTop` and `LeftToRot` (Washline's roofs), and what neighbours lost in `data/treasures.json` (`core/treasures.gd`). Home hands over at dusk and takes back in the morning with `SceneSwap` |
| `relay/` | The relay's rules, with no nodes: `RelayRunner` steps through one call or text, `RelayDirector` decides which are due, reading the game through a `RelayState`; `RelayScripts` loads the lines from `data/relay/`. `GameRelayState` answers the director from GameState. The game plays `data/relay/static_tide_scripts.json`; Deadcast's scripts are only test data |
| `deduce/` | `DeduceBoard`: a job's board, the fill-in lines answered from the bank and checked as a batch (a wrong check says only "one of these is wrong"), with no nodes; boards are in `data/boards/`. `JobBook`: which jobs are open, solved or told, from `data/jobs/`; `WordBank`: the words landed so far |
| `terminal/` | The barge's terminal, in its own green look (IBM Plex Mono, OFL, licence beside it): `TerminalScreen` draws it in a SubViewport shown on the cabin's aft wall and, while in use, fullscreen through `TerminalView` with the CRT over it; `TerminalStyle` is its palette. `TraceApp` (rules) and `TraceView` (drawing) are the Signal trace app, tonight's dive played on the terminal; `RelayApp` and `RelayView` are RELAY, the calls and texts due; `BoardApp` and `BoardView` are BOARD, the open jobs' boards; the trace's CAM 02 shows the ward's camera on the night rig at the stern. `ReelApp` is the rules for day fishing at a spot; `FishMode` plays it from the bow (ADR 0004) |
| `story/` | `Story`: what Rui, Hex, Yuki and the dock regulars say as the story moves on, as `StoryBeat`s whose `StoryEffect`s `GameState.apply_story_effects` performs |
| `world_v2/` | The ward: `kit/` builds its shapes, baked into `parts/`; `look/` draws ink, water, light and weather; `ward_places.gd` says where things are and what the tug can't go through, `ward_decks.gd` where you can walk. `WORLD_V2.md` has the decisions and how to rebuild it |
| `home/` | Home: `home.gd` runs it, `rooftop_plan.gd` says where everything is, `rooftop_decks.gd` where you can walk, `rooftop_kit.gd` draws it with the ward's kit, `home_talk.gd` says what people say, from `data/talk.json`, `keepsakes.gd` draws what's been returned, `roof_signs.gd` the mended signs, and `home_signs_mode.gd` watches them light |
| `world/` | `zone.gd`, what every place you live in shares (menus, talk, sleep, the hour and the weather), and the game in the ward: `ward.gd` runs it, `camera_rig.gd` points the camera, `menus/` has one object per menu, `modes/` one controller per mode. The barge and what its upgrades look like, walking ashore, and the fish as faceted models. `part_kit.gd` has the shapes and materials the tug's fittings are built from |
| `world/look/` | Shaders for the picture's grade, the wake, bites and rises; `ProcMesh`, which builds and merges meshes; the ward's own script (`WardScript`) |
| `assets/kenney/` | Steam Deck input glyphs (CC0) |
| `ui/` | HUD, dialogue, menus, the ship log (`ship_log_view.gd` and its jobs, records and fish pages); `InputGlyphs` (pad or keyboard: Steam Deck glyphs or keycaps in `PromptBar`, and the cursor hides on a pad) |
| `tests/fast/`, `tests/slow/` | gdUnit4 suites; the slow ones play the landing targets and the whole campaign |
