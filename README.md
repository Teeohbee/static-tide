# Static Tide

A cosy cyberpunk fishing story. Live on a little barge in the Saltlight Ward, a flooded neon district where it
never stops raining. Fish the canals, fill your fish log, sell your catch to Auntie Rui at her noodle stall, and
reel up drives and packets that Hex, a retired netrunner, decodes into the story of why the ward flooded.

The ward: the Saltlight canals, the Washline Cut and its flooded arcade, the Floodgate and the estuary beyond,
with sixteen fish, six data shards, two locals, one gear upgrade and a story with an ending and an epilogue. Everything you see and hear is made in code. Built with
Godot 4.7 for SteamOS (controller first).

## Controls

| | Controller | Keyboard |
|---|---|---|
| Steer the barge | Left stick or D-pad | WASD or arrow keys |
| Fish / talk / choose | A | Space or Enter |
| Cast | Hold A, let go | Hold Space, let go |
| Hook | A when the float dips | Space |
| Reel | Hold RT (or A) | Hold Shift (or Space) |
| Fight the fish | Stick against its run | A/D against its run |
| Back / stop fishing | B | Backspace or B |
| Rest until morning or evening | X | R |
| Fish log | Y | Tab or L |
| Pause | Menu (Start) | Escape |

## How it plays

- **The map.** The main canal runs from Rui's stall at the west end out through the Floodgate, where TIDEWARDEN's
  sluice gate hangs over the water, into the Halcyon Estuary. Upper Halcyon, the dry city, lights up the far shore;
  its harbour boom marks the edge of the water you can sail. The side canal runs north to the storm drain, and the
  Washline Cut runs south under the laundry to the Arcade Basin.
- **Spots.** Glowing rings on the water: the Neon Canal by the old shrine, the Market Dock by Rui's stall, the
  Storm Drain by Hex's workshop, the Sunken Arcade, the Floodgate and the Estuary Light. Each has its own fish, and
  some only bite by day or at night. Resting on the barge skips to the next morning or evening.
- **The reel.** Reeling raises line tension, faster while the fish runs. Let go before the bar reaches the red
  line, and push the stick against the run (the arrows) to ease it. Let go too long and the fish slips away.
- **Heavy fish** (Cablejaw Pike, Rustback Catfish, Rivet Sturgeon, Old Halcyon) snap the starter reel. Rui sells the carbon-weave reel for
  250 credits.
- **Data shards** come up at the canal, then the market, then the drain, in that order. Hex decodes one a visit.
  After all three, tell Rui. Three more wait at the arcade, the Floodgate and the Estuary Light.

The game saves after every catch, sale and conversation, to `user://save.json`
(`~/.local/share/godot/app_userdata/Static Tide/` on Linux).

## Development

    godot --headless -s plug.gd install     # installs gdUnit4 (gd-plug exits 255 even when it works)
    tests/run.sh                            # all tests, headless
    godot --headless --path . -s res://tools/reel_balance.gd    # how hard each fish is to land

Screenshots without a controller (uses a virtual display; needs a Vulkan driver):

    xvfb-run godot --path . res://tools/screenshot.tscn -- --out=/tmp/shots --hour=21

Releases: push a `v*` tag. CI runs the tests, exports `StaticTide.x86_64` and publishes a GitHub Release, which
the Steam Machine's launcher picks up (`steam/game.conf`).

## Where things are

| Folder | What |
|---|---|
| `core/` | `GameState` (everything saved), `FishDb` (which fish bite where), `Ambience` (rain, chimes and the ambient synth score, made in code), `Score` (the music's chords and synth voices) |
| `data/fish.json` | Every fish and data shard |
| `fishing/` | `FishingSession`: the rules of one cast, with no nodes, so tests can play it |
| `story/` | `Story`: what Rui and Hex say as the story moves on |
| `world/` | The ward (`ward.gd` runs the game, `ward_builder.gd` lays out the map and the canals, `outer_ward.gd` builds the Washline Cut, the arcade, the Floodgate and the estuary, `district_kit.gd` dresses it all), the barge |
| `world/look/` | The rain and neon look: night environment, rain, wet surfaces, canal water, neon signs, the bevelled mesh kit, Kenney loader and shaders, and the Upper Halcyon skyline (`skyline/`) |
| `assets/kenney/` | CC0 Kenney model kits (city, retro urban, watercraft) |
| `lookdev/` | The look-dev test scene for trying the look on its own |
| `ui/` | HUD, dialogue, menus, catch card, fish log, fishing overlay |
| `tests/fast/` | gdUnit4 suites |
