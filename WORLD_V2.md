# World v2

The new world, rebuilt from `reference/ward/`. If context is lost: read this, then
`reference/ward/gold-ink-package/SPEC.md`, then look at its screenshots.

Truth order when the reference disagrees with itself: screenshots, then `source/`, then `SPEC.md`.

## Where things stand

See the checklist. The last ticked box is the last thing committed.

- [x] Step 0: git clean, reference read, `.gdignore`, game studied, renderer checked, real screenshot taken, tests green
- [ ] **Stage 1: match the reference**
  - [ ] Meshes: kit, pieces, bake, checked against the reference's own geometry
  - [ ] Look: surfaces, light volume, shadows, ink, water and mirror, sky, fog, rain, bloom
  - [ ] City: towers, adverts, crowd, trams, wheel, airship, fireworks
  - [ ] Clock: day curves, lamps coming on, tug, carriage, fan, turbine
  - [ ] Side-by-sides: dawn, midday, dusk, night, dry and rain; differences logged
- [ ] **Stage 2: a real place**
  - [ ] Backs and sides of the towers, undersides
  - [ ] Walkways joined up, safe edges, collision on foot and afloat
  - [ ] Boarding points, open water, a limit short of the city
  - [ ] Water lines fixed to the world from above (SPEC section 14)
- [ ] **Stage 3: connect the game**
  - [ ] Places, docks, spots, characters, shop, sounds
  - [ ] Tug look on the barge's controls
  - [ ] Clock, weather, saves
  - [ ] Characters lit by the ward; outline setting for characters
- [ ] **Stage 4: test and optimise**
  - [ ] Performance, worst views
  - [ ] Playthrough: routes, boat, interactions, save and reload, a full day
  - [ ] Stage 1 stills repeated
- [ ] New world is the default; old files listed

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

- **One picture pass.** Ward surfaces write display-space colour, and object id, thin flag and role in alpha. A
  `CompositorEffect` draws sky, water, ink, fog, glow and rain from colour, depth and normals. The mirror is a half-size
  viewport with its own small effect.
- **Meshes are baked** from `world_v2/kit/` into reusable scenes, checked against the reference's vertices.
- **Look clock.** The game holds dusk at 18:00 and wakes you at 7:00. The look reads those as the reference's 19:15 and
  06:15, so players see the reference's dusk and dawn.

## Gameplay code changed

None yet.

## Remaining differences from the reference

None logged yet.

## Known problems

None logged yet.
