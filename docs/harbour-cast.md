# Harbour cast and the 1974 restyle: progress

Eight new character models replace the old cast, and the ward moves to match them. The city was built in 1974; the tech was
bolted on later. If context is lost, start here.

## Where things stand

- [x] Phase 1: discovery. No game files changed.
- [x] Casting, look and slice approved by Toby, 2026-12-23
- [x] Phase 2: Rui, her stall and her shop. Approved by Toby, 2026-12-23
- [x] Phase 3: the rest of the cast, 2026-12-23
- [x] Phase 4: the rest of the ward, 2026-12-23
- [x] Phase 5: checks, frame time, [style guide](style-guide.md), 2026-12-23

Branch: `feat/harbour-cast`, from `main` at 914cf31.

## The existing cast

(c) is confirmed by the file named; (i) is inferred. All figures are built by `world/figure_kit.gd`; places are in
`world_v2/ward_places.gd` and `world_v2/ward_world.gd`; portraits in `ui/portrait_kit.gd`; names, colours and voices in
`ui/ui_kit.gd`. Lines are in `story/story.gd` unless noted.

| Who | Role and manner | Weight | Where | Recognisable by |
|---|---|---|---|---|
| The fisher | The player; never named, no gender given (c, `docs/lore.md`) | Lead | Barge bow, all decks, shop | Mustard raincoat, teal knit cap, teal scarf (c, `world/fisher_figure.gd`) |
| Auntie Rui | Noodle stall, bait and gear; brusque, warm, widow of Mei (c) | Main | Stall by day, shop counter at night | Squat, grey bun, glasses, oxblood coat, cream apron, arms folded (c, `RUI_SPEC` in `world/ward_builder.gd`) |
| Hex | Fixes gear, reads records; dry; "she" (c); once ran the seawall's firewall (c, `core/locals.gd`), so 50 or older (i) | Main | Fuel Landing | Tall, green fin of hair, glowing green visor, collar up, bag (c, `HEX_SPEC`) |
| Yuki Sato | Waited for her sister; curt, then kind (c) | Job 1 | Gallery A | Long dark hair, mustard scarf, dark green coat (c, portrait) |
| Sefa (`regular`) | Dock worker, "he", six at the flood, so about 36 (c, `docs/lore.md`) | Job 2 | Seated in the shop | Brimmed hat, rust coat (c, portrait) |
| Ines (`watcher`) | Watches the canal every night; Joon's wife (c) | Job 3 | Main bridge | Shades, collar up, oxblood coat (c, portrait) |
| Pell (`courier`) | Courier, bad knees, good bike (c, `data/relay/static_tide_scripts.json`); no gender given | Job 4 | Gallery B | Rust cap, satchel strap (c, portrait) |
| Old Bo (`bo`) | Fishes the quay, listens to the tide line; "he" (c) | Job 6 | Raft Garden | Rust beanie, grey temples (c, portrait) |
| Marta | Finds work for people with boats; dry; about 52 (i) | Job 5 | Relay calls only | Bob, high collar, earpiece (c, portrait) |
| TIDEWARDEN | The seawall's mind | Finale | Voice only | A diamond mark |
| Mei, Mira, Joon, Tavita, Venn, Mariana | Named in records only (c, `data/dive_sites.json`) | Backstory | Mei's photograph is a blank frame in the shop | - |

Passers-by are dressed at random in 3D, so Yuki, Sefa, Ines, Pell and Bo don't match their own portraits today. The portraits
win.

Code that touches the figures: `world/barge.gd`, `fisher_figure.gd`, `figure_idle.gd`, `figure_pose.gd`, `fishing_poses.gd`,
`walker.gd`, `ashore.gd`, `ward.gd`, `camera_rig.gd`, `modes/walk_mode.gd`, `story/story_staging.gd`; tools `figure_lineup`,
`head_check`, `screenshot`, `perf_probe`, `ward_player`; tests `test_segmented_figures`, `test_figure_archetypes`,
`test_figure_faces`, `test_planed_heads`, `test_slim_coats`, `test_ward_wardrobe`, `test_walk_cycle`, `test_fishing_poses`,
`test_look_and_turn`, `test_dialogue_staging`, `test_portrait_kit`.

## Proposed casting

| Existing | New model | How | Keeps |
|---|---|---|---|
| The fisher | NeonAngler | Merge | Mustard jacket, teal scarf; the game's own rod |
| Auntie Rui | TrawlerBoss | Merge | Cream apron; a ladle in place of the gaff hook |
| Hex | DeepDiver | Merge | Green visor pushed up on the brow, green streak in the hair |
| Pell | NetRunner | Merge | Satchel, rust cap clipped to its strap |
| Old Bo | SwampDrifter | Merge | Grey in the plaits, a transistor radio |
| Ines | - | Rebuild | Long oxblood coat, collar up, shades |
| Yuki | - | Rebuild | Long dark hair, mustard scarf, koi feed tin |
| Sefa | - | Rebuild, seated | Brimmed hat, rust work coat |
| Marta | - | Portrait only | Bob, high collar, earpiece |
| New extras | DocksideSoul, DiscoEelHunter, HarbourDetective | NPCs, 2-3 variants each | Silent, no prompts, clear of the walk maps |

## Where the new cast is made

| Who | Made by | Wears or holds beyond the model |
|---|---|---|
| Player | `HarbourCast.fisher` | Jacket dyed mustard, teal scarf; the barge's rod and reel |
| Rui, Hex, Pell, Bo | `HarbourCast.rui`, `hex`, `pell`, `bo` | Ladle and apron; visor and green streak; satchel and cap; radio and grey plaits |
| Ines, Yuki, Sefa | `HarbourLocals`, sewn by `HarbourTailor` with `HarbourPrints` | Shades and binoculars; scarf and koi feed; brimmed hat, noodles and chopsticks |
| Extras, two looks each | `HarbourCast.bystander`, placed by `WardPlaces.bystanders` | Dyed clothes and hair |
| Marta | `ui/portrait_kit.gd` | - |

## Rigs

| | Old figures | The eight |
|---|---|---|
| Build | 11 rigid parts, made in code | One skinned mesh, 34 bones, same names on all; held items on `BoneAttachment3D` |
| Rest | Arms down (the pose is baked in) | A-pose, arms 45 degrees out, bone rests unrotated |
| Faces | -Z | +Z |
| Origin, scale | Feet, metres, about 1.8 m | Feet, metres, 1.71 to 2.11 m with hair |
| Clips | None: poses are code (`FigurePose`) | `Idle`, 8 s |
| Triangles | Up to 800 | 1,541 to 1,793, with one to five 1024 px prints each |

The project has no `Skeleton3D`, `AnimationPlayer`, `AnimationTree`, physics body or navmesh.

## Decisions and findings

- **Outlines (Toby, 2026-12-23):** the world keeps its ink; the characters lose theirs. "Outlines on people" goes off by
  default. The ward is recoloured and relit, not replaced. In phase 2, soften the brightest lines up close, move the dark
  ones from navy to brown, and record it in an ADR beside 0011.
- **The player (Toby, 2026-12-23):** NeonAngler, with a mustard jacket and teal scarf. No cap, and no rebuild of the raincoat.
- **Rui's arm (Toby, 2026-12-23):** TrawlerBoss keeps the mechanical arm, with a ladle locked into the wrist in place of the
  hook. It has to read as a ladle at a glance: an open, hollow bowl set at an angle to a long handle, not a ball on a stick.
- **Phase 2 (Toby, 2026-12-23):** casting and palette approved. The slice is Rui, her stall and her shop; the player stays as the
  old fisher until phase 3.
- **Balance (Toby, 2026-12-23):** the 70s look is good, but the rest of the ward goes closer to 50/50 with cyberpunk, up from
  the brief's 70/30. Rui's stall and shop were approved at the old balance. ADR 0013 records how.
- The ward draws itself (ADR 0011): Godot's lights, fog and `WorldEnvironment` do nothing there. The restyle happens in
  `world_v2/look/` and `world_v2/kit/`, then a re-bake.
- Tried in a scratch copy: the eight under a print-reading version of `ward_thing.gdshader`. Prints, facets, lamps and
  shadows all work.
- `harbour_import.gd` fails this project's strict typing (`for i in`), and then every print is lost. Needs `for i: int in`.
- The period kit is `world_v2/kit/ward_period.gd`: fat lettering, stripes, awning, tins, bowls, tubs, globe lamps, telly,
  payphone, jukebox, clock. Phase 4 added monitors, a fuel pump, painted bands (`ribbon`, `supergraphic`)
  and the harbour mark. What marks each fishing spot is in `world_v2/kit/ward_marks.gd`.
- Rui stands on a duckboard behind the shop counter, 26 cm up, so she can be seen over it. Walk maps are unchanged.
- A model's `stance` holds a pose over its idle clip and gives way to gestures; Rui's keeps the ladle up.
- **Feet and hands (phase 3):** `HarbourFigure.still` fades the model's idle clip out, so the limbs go exactly where the segments
  put them. The walk uses it for planted feet and the barge for hands on the rod. `HarbourFigure.grip` closes a hand round a bar.
- **The reel moved** from 35 cm up the rod to 10 cm, between the hands, and has a handle that turns. The right hand works it in a
  fight; before, it cranked at nothing.
- **Rebuilt, not re-dressed:** Ines, Yuki and Sefa are cut in code on the cast's 34 bones, so they move by the same rig. Their
  heads are `FigureKit`'s planed ones. Only the skeleton comes from a model.
- **Dye and repaint:** `HarbourFigure.dye` recolours one cloth in the shader and `repaint` recolours facets, so a second look
  needs no second file. Give the shader a `Vector4`: Godot makes a `Color` linear.
- **Extras** stand on balconies and the crane's bridge, which no walk map covers. `test_ward_bystanders` keeps them there.
- Portraits now have their own skin colours in the film look, in place of bone.
- **Ties to the city:** cloth below about 20 cm is darkened as if wet, and everybody wears one enamel pin, a low sun over a wave
  (`HarbourProps.pin`, fixed on by `HarbourFigure.pin_on`). It is only a picture; it has no name in the game. The same mark is on Hex's crate and one of her
  screens, the market counter, the tide gauge and the estuary light.
- **Cost:** `HarbourFigure.gather` pours a body's plain surfaces into one, the prints are compressed, and held or worn things
  aren't drawn past 40 m.
- `FigureKit` still makes the old world's crowd, the fish and the strangers' silhouettes, but nobody in the ward.
- Frame time after the slice, Deck preset at 1280x800, average / 1% low fps, mean of the runs (three before, two after):
  sail 76.2 / 48.8 to 75.8 / 51.2; fish 68.9 / 45.2 to 70.1 / 47.4; haul 84.6 / 55.1 to 84.2 / 55.3; walk 75.8 / 54.2 to
  73.0 / 50.1; tour 76.3 / 50.4 to 75.9 / 51.0. Peak video memory is the same, 401.8 MB. Measured on a Mac, not a Deck.
- Frame time after phase 3, same preset and machine, mean of four runs each of the end of phase 2 and of phase 3: sail 76.1 / 44.8
  to 74.7 / 46.0; fish 70.0 / 44.4 to 68.4 / 44.0; haul 85.0 / 56.2 to 85.9 / 55.7; walk 73.5 / 49.7 to 73.7 / 48.8; tour
  76.2 / 48.0 to 75.7 / 48.7. About 25 more draw calls. One stray frame moves a run's 1% low by up to 20 fps.
- The probe's video memory is what the driver reserves, in steps of 128 MB, so it jumps between runs of the same build. Counted
  directly, phase 3 adds 9 MB of textures and 4 MB of buffers.

## The rest of the ward (phase 4)

| Place | 1974 | Cyberpunk |
|---|---|---|
| Fuel Landing | Avocado pump with a glass globe | Hex's wall of fifteen old monitors, some dead |
| Neon Canal | Three painted bands up tower A, round to the canal and down tower B | Magenta and cyan tubes under the main bridge |
| Market Dock | Striped counter, ice crates, a fat tin fish | The fish lit from inside, ringed in magenta; a price screen |
| Storm Drain | Striped lintel, valve wheel | Green light behind the bars, a cyan level strip |
| Raft Garden | Striped raft, telly, tins | Magenta grow lights over the plants |
| Sunken Arcade | Oxblood cabinet with striped sides, a second one drowning | A lit marquee and a game still running |
| Floodgate | Fat painted bands | A column of lights, cyan to red, and a dish |
| Estuary | Striped hull | Amber light, solar panels, a red aerial |
| The city | - | Adverts in full colour, cyan and magenta windows, light on the water; violet night sky |

- Bands, screens and marks are flat shapes 1 to 2 cm off what they're painted on: `test_ward_audit` fails two faces in one plane.
- Lamplight only reaches the space between the towers. Anything meant to be seen at night further out has to be lit itself (`Role.LAMP`).
- `Role.LAMP`, `NEON`, `CLOTH`, `LEAF` and `CABLE` can't hold anything up in the audit, so the fish has a steel spine inside it.
- Places, collision, moorings and routes haven't moved. Four landmarks were turned to face the boat (`WardPlaces.LANDMARK_TURNS`).
- Frame time after phase 4, Deck preset at 1280x800 on the same Mac, average / 1% low fps, four alternating runs of each build pooled,
  8 s a leg: sail 74.0 / 49.3 to 74.7 / 48.1; fish 69.3 / 49.1 to 68.2 / 50.1; haul 83.3 / 57.7 to 85.9 / 57.8; walk 69.9 / 46.3 to
  72.5 / 47.1. Draw calls are the same. Still not measured on a Deck.
