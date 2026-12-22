# Static Tide

A cosy cyberpunk fishing story. Live on a little barge in the Saltlight Ward, a flooded neon district where it
hardly ever stops raining. Fish the canals by day, fill your fish log and sell your catch to Auntie Rui at her noodle
stall. By night, haul up the records that tell the story of why the ward flooded.

The ward: the Saltlight canals, the Washline Cut and its flooded arcade, the Floodgate and the estuary beyond,
with twenty-one fish, jobs to solve from the records you haul by night, three regulars and more on the quays, gear and barge upgrades, and a story with an ending and an epilogue. Nearly everything you see and hear is made in code. Built with
Godot 4.8 for SteamOS (controller first).

## Controls

| | Controller | Keyboard |
|---|---|---|
| Steer the barge / walk | Left stick or D-pad | WASD or arrow keys |
| Turn the camera (on foot) | Right stick | Q / E |
| Step ashore / board / go in / talk | A | Space or Enter |
| Fish / use the terminal / choose | A | Space or Enter |
| Cast | Hold A, let go | Hold Space, let go |
| Hook | A when the float dips | Space |
| Reel | Hold RT or R1 (or A) | Hold Shift (or Space) |
| Fight the fish | Stick against its run | A/D against its run |
| Back / stop fishing | B | Backspace or B |
| Cabin: rest, aquarium, decor, terminal | X | R |
| Ship log | Y | Tab or L |
| Pause | Menu (Start) | Escape |

## How it plays

- **The barge.** Point the stick where you want to go and the barge steers there like a boat: it carries its
  way, turns tighter at speed, and pulling back backs it up slowly. Simple steering (settings) drifts it straight
  where you point instead.
- **The map.** The main canal runs from Rui's stall at the west end out through the Floodgate, where TIDEWARDEN's
  sluice gate hangs over the water, into the Halcyon Estuary. Upper Halcyon, the dry city, lights up the far shore;
  its harbour boom marks the edge of the water you can sail. The side canal runs north to the storm drain, and the
  Washline Cut runs south under the laundry to the Arcade Basin.
- **Spots.** Each has a landmark to steer for: a lantern buoy on the Neon Canal by the old shrine, a lit mooring post
  at the Market Dock by Rui's stall, a trash rack at the Storm Drain by Hex's workshop, a cabinet at the Sunken Arcade,
  a tide gauge at the Floodgate and a bell buoy at the Estuary Light. Fish break the surface as you come near, more
  often when something is in that isn't always there. Each spot has its own fish, and
  some only bite by day or at night. The clock runs through the day and holds at dusk until you moor at a fishing spot for the night; resting by day skips to dusk, and sleeping after the night (or skipping it) brings the next morning.
- **The night.** Three hauls at the site you moored at, on the terminal's SIGNAL TRACE: hold A to haul, let go on amber.
  A clean haul lands a record whole, a messy one blacks out some of its words. The words fill the blanks on a job's
  BOARD, RELAY brings the calls, and the ship log keeps the jobs and records.
- **The reel.** Reeling raises line tension, far faster while the fish runs if you don't push the stick against it.
  Each kind fights its own way (darters, sulkers, jumpers, glitchy ones that flip mid-run) and every run is
  told a beat early: the chevrons flicker by the float. Let go before the arc reaches the red line; reel while it
  rests and it tires, and comes in fast. Let go too long and it slips away. Easy reel (settings) never snaps.
- **Heavy fish** (Cablejaw Pike, Rustback Catfish, Rivet Sturgeon, Old Halcyon) snap the starter reel. Rui sells the carbon-weave reel for
  250 credits.
- **Ashore.** Tie the barge up at a mooring (the Market Jetty by Rui's, the Home Mooring on the south quay, the
  Drain Steps under Hex's) and walk the quays. Go into Auntie Rui's shop through the lit door beside her stall,
  talk to Rui (at her stall until night, then at her counter), Hex at her workshop, and the locals who stop for a word on the way. Walk back to the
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
  the retro filter, the terminal's CRT, rumble, hold or toggle reeling, buttons and keys, text size and speed, screen
  effects, easy reel, simple steering, brisk walk, spot outlines).
- **Arcade look.** Indigo fog and cool neon light across the ward, strongest at the Sunken Arcade. It's on by
  default; Pause → Settings → Display turns it off, which brings back the earlier look and the retro filter.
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
    godot --headless --fixed-fps 60 --path . res://tools/ward_campaign.tscn -- --skip=13    # the campaign played through the ward with pressed buttons, here from night 14; about a minute for all of it

Screenshots without a controller (uses a virtual display; needs a Vulkan driver):

    xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21
    xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --set=foot   # just the on-foot shots
    tools/review_shots.sh /tmp/shots   # the look review's night, day and on-foot sets, pad glyphs, for before/after

Frame time: a scripted tour (sail, fish, haul, walk on a downpour night) on the Deck preset at 800p, writing
`frames.csv`, `summary.csv` and a still per leg. Needs a real display, not `--headless`; on macOS `open -g -n -W -a
Godot --args ...` keeps it out of the way.

    godot --windowed --resolution 1280x800 --path . res://tools/perf_probe.tscn -- --out=/tmp/perf [--quality=high] [--seconds=15]

The probe runs with the Arcade look on. For the matched Washline sail and Arcade fishing legs, run it twice with
`--arcade=current` and `--arcade=trial`. Use separate output directories.

Releases: push a `v*` tag. CI runs the lint and the fast tests, exports `StaticTide.x86_64` and publishes a GitHub Release, which
the Steam Machine's launcher picks up (`steam/game.conf`).

## Where things are

| Folder | What |
|---|---|
| `core/` | `GameState` (everything saved, as save version 3: an older save isn't loaded, and New game copies it to `save_old.json` first), `FishDb` (which fish bite where), `Calendar` (seasons and weather), `Bait`, `Locals` (friendship and gifts), `Upgrades` (gear, barge and decor rules), `ShipLog` (what the log's jobs and records pages and the HUD's lead say, worked out from the save), `Ambience` (rain, chimes and the ambient synth score, made in code), `Haptics` (rumble as named cues, scaled by the Rumble setting), `Score` (the music's chords and synth voices), `Lifecycle` (the breadcrumb log in `user://lifecycle.log`: start and version, heartbeat, stalls and every step of shutdown, for chasing hangs), `DisplayScaling` (3D drawn at no more than 1440 lines and FSR-scaled above that, so a 4K TV costs no more than 1440p) |
| `data/fish.json` | Every fish |
| `data/upgrades.json` | Every upgrade tier and piece of decor: costs, stats, and what Rui and Hex say when you buy |
| `fishing/` | `FishingSession`: the rules of one cast, with no nodes, so tests can play it |
| `dive/` | `DiveSession`: one night's dive at one site, a state machine over its hauls (which record comes up, the pity rule, clean/messy/snap landings, what stays redacted); `HaulSim`: the rules of one haul by night (load, hits, snap), with no nodes; its dials are in `data/haul_dials.json`, and `tools/haul_balance.gd` prints how simulated players fare. Each site's records are in `data/dive_sites.json` |
| `relay/` | The relay's rules, with no nodes: `RelayRunner` steps through one call or text, `RelayDirector` decides which are due, reading the game through a `RelayState`; `RelayScripts` loads the lines from `data/relay/`. `GameRelayState` answers the director from GameState. The game plays `data/relay/static_tide_scripts.json`; Deadcast's scripts are only test data |
| `deduce/` | `DeduceBoard`: a job's board, the fill-in lines answered from the bank and checked as a batch (a wrong check says only "one of these is wrong"), with no nodes; boards are in `data/boards/`. `JobBook`: which jobs are open, solved or told, from `data/jobs/`; `WordBank`: the words landed so far |
| `terminal/` | The barge's terminal, in its own green look (IBM Plex Mono, OFL, licence beside it): `TerminalScreen` draws it in a SubViewport shown on the cabin's aft wall and, while in use, fullscreen through `TerminalView` with the CRT over it; `TerminalStyle` is its palette. `TraceApp` (rules) and `TraceView` (drawing) are the Signal trace app, tonight's dive played on the terminal; `RelayApp` and `RelayView` are RELAY, the calls and texts due; `BoardApp` and `BoardView` are BOARD, the open jobs' boards; the trace's CAM 02 shows the ward's camera on the night rig at the stern. `ReelApp` is the rules for day fishing at a spot; `FishMode` plays it from the bow (ADR 0004) |
| `story/` | `Story`: what Rui, Hex, Yuki and the dock regulars say as the story moves on, as `StoryBeat`s whose `StoryEffect`s `GameState.apply_story_effects` performs |
| `world/` | The ward (`ward.gd` runs the game, `camera_rig.gd` points the camera for each kind of shot, `menus/` one object per menu (Rui, Hex, gifts, bait, shops, cabin, tank, pause, settings, remapping), `modes/` one controller per mode (title, cold open, roam, fish, dock, walk, dialogue, hint, menu, log, terminal, credits), `ward_builder.gd` lays out the map and the canals, `outer_ward.gd` builds the Washline Cut, the arcade, the Floodgate and the estuary, `district_kit.gd` dresses it all), the barge and `barge_dressing.gd` (what the upgrades look like), walking ashore (`walk_map.gd` the rules, `walker.gd` the fisher on foot, `fisher_figure.gd` the model and its `animate` hook), the fish as faceted models (`fish_kit.gd`, from each fish's `shape` in `data/fish.json`), and Rui's shop (`rui_shop.gd`) |
| `world/look/` | The rain and neon look: night environment, rain, wet surfaces, canal water, neon signs, the bevelled mesh kit, Kenney loader and shaders, and the Upper Halcyon skyline (`skyline/`) |
| `assets/kenney/` | CC0 Kenney model kits (city, retro urban, watercraft) and Steam Deck input glyphs |
| `lookdev/` | The look-dev test scene for trying the look on its own |
| `ui/` | HUD, dialogue, menus, the ship log (`ship_log_view.gd` and its jobs, records and fish pages); `InputGlyphs` (pad or keyboard: Steam Deck glyphs or keycaps in `PromptBar`, and the cursor hides on a pad) |
| `tests/fast/`, `tests/slow/` | gdUnit4 suites; the slow ones play the landing targets and the whole campaign |
