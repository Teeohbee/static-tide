# World v2

Colour, props and people have since moved to 1974: see `docs/harbour-cast.md` and ADR 0012. The rest of this still holds.

The new world, rebuilt from `reference/ward/`. If context is lost: read this, then
`reference/ward/gold-ink-package/SPEC.md`, then look at its screenshots.

Truth order when the reference disagrees with itself: screenshots, then `source/`, then `SPEC.md`.

## Where things stand

See the checklist. The last ticked box is the last thing committed.

- [x] Step 0: git clean, reference read, `.gdignore`, game studied, renderer checked, real screenshot taken, tests green
- [x] **Stage 1: match the reference**
  - [x] Meshes: kit, pieces, bake, checked against the reference's own geometry
  - [x] Look: surfaces, light volume, shadows, ink, water and mirror, sky, fog, rain, bloom
  - [x] City: towers, adverts, crowd, trams, wheel, airship, fireworks
  - [x] Clock: day curves, lamps coming on, tug, carriage, fan, turbine
  - [x] Side-by-sides: dawn, midday, dusk, night, dry and rain; differences logged
- [x] **Stage 2: a real place**
  - [x] Backs and sides of the towers, undersides
  - [x] Walkways joined up, safe edges, collision on foot and afloat
  - [x] Boarding points, open water, a limit short of the city
  - [x] Water lines fixed to the world from above (SPEC section 14)
- [x] **Stage 3: connect the game**
  - [x] Places, docks, spots, characters, shop, sounds
  - [x] Tug look on the barge's controls
  - [x] Clock, weather, saves
  - [x] Characters lit by the ward; outline setting for characters
- [x] **Stage 4: test and optimise**
  - [x] Performance, worst views
  - [x] Playthrough: routes, boat, interactions, save and reload, a full day
  - [x] Stage 1 stills repeated
- [x] New world is the default; old files listed

## The machine and the renderer

Godot 4.8, Forward+ (already the project's, and what SPEC section 13 asks for), so nothing to switch. Targets Linux
(Steam Deck, Steam Machine). Built on an M4 MacBook Air.

Stills: any scene run with `godot --path .` renders for real on this Mac (checked). `--headless` doesn't.

Performance target (the project's own): Deck preset 40 fps average, 33 fps 1% low at 1280x800 (`tools/perf_probe.tscn`).

Test baseline before any change: 1,225 cases, all passing.

## What the game needs from the world

The game is `world/ward.gd` (`Ward`), one mode at a time (`world/modes/`). It asked `WardBuilder` for places.

| Need | Was | Used by |
|---|---|---|
| Barge start | `BARGE_START` | new game, continue, back to title |
| Fishing and night sites, 6 | `SPOTS`: canal, market, drain, arcade, floodgate, estuary | roam, fish, terminal, sonar, `SpotMarkers`, `FishRises` |
| What marks each site | `LANDMARKS` | `SpotLandmarks` |
| Moorings, 3 | `DOCKS`: jetty, home, drain (barge pose, heading, step) | `Ashore`, `DockMode` |
| Named locals | `LOCALS`: rui, hex (reach from the barge); `locals` figures with an `Idle` child | talk, staging, `Ashore.place_rui` |
| Passers-by | `PASSERSBY`: courier, watcher, bo, yuki | `WalkMode`, `Story.passerby` |
| Rui's shop | `RUI_DOOR`, `RuiShop` (a room far off, own walk map, regular, cat) | `Ashore`, camera |
| Regions on the HUD | `region_at`, `REGION_NAMES` | roam |
| Water | `in_water`, `WATER_RECTS` | barge, camera, rises |
| Walking | `WalkMap` (flat rectangles; no physics anywhere in the game) | walker, camera |
| Koi | `koi_lights`, `show_koi_fish` | ending |
| Camera shots | title drift, seawall, shrine, stall, cold open | `CameraRig`, `StoryStaging`, `ColdOpen` |
| Time and weather | `_apply_time_of_day`, `apply_weather_look`, six weathers | all modes |
| Sounds in place | `SoundEmitters` | ambience |
| CAM 02 | a second viewport on the same world | Signal trace |
| Lightning | `flash` | storm |

Saves hold no position (`GameState.save`): every load starts at `BARGE_START`, so an old save can't point at a missing
place. Kept that way, with a test.

NPCs stand still or idle; nothing navigates, so there is no navmesh to rebuild.

The clock (`core/clock.gd`): day 7 to 18, dusk held at 18:00 until a site is chosen, night 21 to 5.

## Decisions

- **One picture pass.** Ward surfaces write display-space colour. Godot forces alpha to 1 in the opaque pass, so each
  shape's 11-bit id is split: five bits and its kind in roughness (kept exactly in the normal buffer), six in the lowest
  bits of the colour. `WardPicture` draws sky, water, ink and fog from colour, depth and normals; `WardFinish` adds glow
  and rain. The mirror is a half-size viewport under the water, the sun's shadow map a viewport redrawn only when the sun
  or a mover moves, and the lamps' light a 48x32x52 volume filled by a compute shader.
- **Meshes are baked** from `world_v2/kit/` into reusable scenes, checked against the reference's vertices.
- **Look clock.** The game holds dusk at 18:00 and wakes you at 7:00. The look reads those as the reference's 19:25 and
  06:25, so players see the reference's dusk and dawn.

## How to work on it

- `godot --headless --path . -s res://world_v2/tools/bake.gd` after changing `world_v2/kit/`. Then `--import`.
- `godot --headless --path . --import` after changing a `.glsl` or its `.glslinc` (touch the `.glsl`: includes aren't tracked).
- `res://world_v2/tools/shots.tscn` takes the reference's own stills (`--set=wide|views|all`), `world_v2/tools/compare.sh`
  puts each beside its reference. The reference's stills were taken with its clock at 14 s, found by rendering it.
- `world_v2/tools/check_meshes.gd` compares every vertex with a dump of the reference's.

- `tools/ward_route.gd` finds ways about by water and on foot; `tools/ward_campaign.tscn` plays the whole story with it.

More decisions, stages 2 and 3:

- **Doors are links.** The towers' floors join through indoor stairs and one ladder: A blinks you to the next floor.
- **No physics bodies.** The game had none. `WardPlaces` says how far any point is from the walls, `WardDecks` where
  you can stand. The tug's hull is one rounded shape; it slides along walls.
- **`WardPainter`** gives anything added to the ward (tug fittings, people, fish) a material that takes the ward's light
  and ink. The character files are untouched.
- **Outlines on people** (Settings, Display) is the one setting for characters. On by default.

## Gameplay code changed

| File | Change |
|---|---|
| `world/ward.gd` | Runs the new world and look. Old sky, sun, weather, probes and sign handling gone. The dusk wave brings the lamps up. Reach for hailing a local 7.5 to 9 m. One toast's place words |
| `world/barge.gd`, `barge_dressing.gd`, `barge_wake.gd` | The reference tug on the same controls; upgrades re-placed on it; hull collision against the new ward |
| `world/camera_rig.gd` | Shots re-framed for the tug and the decks; keeps out of towers, decks and stalls; fishing shots take the side with a clear view; a new shot for someone behind a counter |
| `world/walk_map.gd`, `walker.gd` | Height comes from the floor under you; more than one level |
| `world/modes/walk_mode.gd`, `dock_mode.gd`, `roam_mode.gd`, `world/ashore.gd` | New places; stairs and the ladder |
| `world/spot_markers.gd`, `fish_rises.gd`, `ward_builder.gd` | New landmarks (`ward_builder.gd`: one call lost its argument) |
| `tools/screenshot.gd`, `perf_probe.gd`, `ward_player.gd`, `ward_campaign` | Re-placed for the new ward (tools, not gameplay) |
| `story/cold_open.gd`, `story_staging.gd` | Camera shots only, no words |
| `core/game_settings.gd`, `world/menus/settings_menu.gd` | "Outlines on people" replaces "Arcade look" |
| `ui/screen_filter.gdshader` | Its colour grade can be turned off; the ward keeps only the glitch on cuts |
| `project.godot` | Shader globals for the look |

Controls, the save format, prices, fish, story text and the reel are unchanged.

### Build and navigation pass

What was wrong and what was done is in `FIXES.md`. Code outside `world_v2/` that changed for it:

| File | Change |
|---|---|
| `world/barge.gd`, `barge_motion.gd`, new `barge_hull.gd` | One smooth hull that slides, turns from a standstill and frees itself |
| `world/modes/roam_mode.gd`, `walk_mode.gd`, new `target_picker.gd`, `target_marker.gd` | One named prompt, chosen by facing and distance, marked, with Next |
| `world/modes/dock_mode.gd`, `docking_path.gd`, `world/ashore.gd` | Wider docking, either way round, eased in; Rui's shop drawn only from inside |
| `world/camera_rig.gd` | Stays out of balconies, the crane's mast, awnings and trusses |
| `world/ward.gd`, `story/story_staging.gd` | Reach for hailing 9 to 7 m; the tug is left out of the koi's last shot |
| `project.godot`, `core/input_remap.gd`, `ui/input_glyphs.gd` | A `next_target` action: LB or C. Old saved bindings that clash are settled |

Saves are unchanged: one written before this pass carries on after it.

Frame time, the probe run on both builds back to back (don't compare with the table further down, taken on another day), Deck preset, 1280x800, downpour, M4 MacBook Air:

| Leg | Before average / 1% low | After average / 1% low |
|---|---|---|
| Sail | 194.5 / 57.9 | 183.9 / 57.5 |
| Fish | 194.1 / 58.4 | 189.3 / 59.5 |
| Haul | 224.1 / 54.2 | 217.9 / 57.2 |
| Walk | 197.0 / 52.3 | 196.2 / 56.9 |
| Tour | 202.5 / 55.6 | 196.9 / 57.7 |

## Remaining differences from the reference

All 23 stills were repeated at the end of stage 4. They score 23 to 31 dB PSNR, within 0.07 dB of stage 2: no drift. The
eight wide pairs and the five lowest-scoring lens views were looked at side by side at the end.

- The reference's two people are gone, as asked. The game's own stand in for them.
- Stage 2 added things the reference never had: the towers' other sides, the lookout, buoys, mooring posts. They cost up
  to 8 dB in the lens views and about 1.5 dB in the wide ones.
- Fireworks: same bursts and beat, different sparks (the reference scatters them at random on every load).
- Line edges differ by a fraction of a pixel: Godot's FXAA isn't the reference's.
- Rain streaks start from a slightly different phase.

## Checks at the end

- Every fast and slow test passes. Seven suites about the old look are skipped, with the reason in each.
- The story plays from title to epilogue by pressed buttons only: 18 nights, 47 catches, with a save, quit and continue
  every other night.
- Every spot, mooring and person can be reached. Every door has a way back. The tug backs out of 40 random corners.
- Fourteen views were nudged by millimetres to look for overlapping faces: only line edges change.
- Looked at in the game: a full day from 05:00 to 23:30, all six weathers, every spot at noon and at 23:00, and a save
  continued in a second run of the game. Continuing a night wakes at dusk, as it always has.
- Late finds, fixed with tests: a ward opened at night had no lamplight on its walls; the sailing camera could stand on
  the lookout; the canal's stone lantern could hide the fisher.

Frame time, `tools/perf_probe.tscn`, Deck preset, 1280x800, downpour at night, on an M4 MacBook Air. Old is one run. New
is the range over three runs, the last on the final code.

| Leg | Old average / 1% low | New average | New 1% low |
|---|---|---|---|
| Sail | 54.2 / 38.8 | 68.3 to 70.8 | 40.9 to 54.1 |
| Fish | 54.6 / 40.7 | 64.7 to 72.9 | 43.4 to 46.9 |
| Haul | 61.9 / 57.5 | 73.1 to 78.8 | 49.4 to 56.3 |
| Walk | 59.2 / 50.5 | 66.6 to 68.7 | 43.0 to 47.9 |
| Tour | 57.5 / 43.9 | 68.8 to 71.2 | 45.8 to 50.8 |

Budget (40 / 33) met. Averages are up on every leg, but the 1% lows for hauling and walking are below the old world's.
Draw calls 606 to about 159, video memory 1,048 to 370 MB.

Eight fixed worst views, same weather: Deck preset 68 to 85 average, lowest 1% low 43.8. High preset at 2593x1458 (the
window wouldn't hold 1080p) 64 to 74 average, lowest 1% low 31.0, in the gallery view.

## Known problems

- Never run on a Steam Deck or on Linux: only this Mac.
- Story text still describes the old map: Rui's "The stall with the lanterns, west end." and others. Left for Toby.
- The mooring names changed (Fuel Landing, The Lookout, Raft Garden) but their Japanese under them is still the old one.
- The crane bridge and the ladder into the water are scenery.
- Godot prints leak warnings as it quits.

## Old files

Nothing has been deleted. **Safe to remove now**, with its test (`test_probe_clock`):

- `world/spot_landmarks.gd`, `world/probe_clock.gd`

**Keep.** The ward loads `world/look/environment/grade_post.gdshader` at every start.

**Safe once `WardBuilder` and `DistrictKit` go.** The tug's fittings, the night rig and the people's looks still borrow
their box, material and spec helpers, so move those first. `DistrictKit` also loads the surfaces, canal water and window
glass below. `tools/figure_lineup.gd`, `fish_lineup.gd` and `head_check.gd` still light themselves with the old night in
`world/look/environment/`, so check them before removing the rest of that folder:

- `world/look/surfaces/`, `world/look/rain/`, the rest of `world/look/environment/`
- `world/look/water/canal_water.gdshader` and `.tres`
- `world/look/props/steam.gdshader`, `window_glass.gdshader`
- `test_arcade_look`, `test_water_motion`, `test_wet_quays`, `test_ward_probes`
- `world/ward_builder.gd`, `outer_ward.gd`, `rui_shop.gd`, `district_kit.gd`
- `world/look/holo/`, `world/look/screens/`, `world/look/skyline/`
- `test_upper_halcyon`, `test_screens_and_holograms`, `test_ward_signs`, `test_ward_reflections`, `test_neon_reflection`
