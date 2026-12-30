# World v2

How Home, the night and the city are built and drawn. It began as a rebuild of `reference/ward/` as a place to play in. That
ward is gone (ADR 0019); its look and its kit are what everything since is made with.

Read this, then `reference/ward/gold-ink-package/SPEC.md`, then look at its screenshots. When the reference disagrees with
itself, trust screenshots, then `source/`, then `SPEC.md`. Colour, props and people have since moved to 1974: see
`docs/style-guide.md` and ADRs 0012 and 0013.

## What's here

| Folder | What |
|---|---|
| `kit/` | `WardMesher` and `WardKit` make shapes, `WardPeriod` the 1974 pieces, `WardCity` the city, `WardTug` RHODA's hull |
| `parts/` | The city, baked: wall, towers, front, crowd, wheel, tram, airship |
| `look/` | `WardLook` runs the picture: the hour's colours, lamps, shadows, mirror, ink, water and weather |
| `tools/` | Baking the city, and checking it against the reference |

Home (`home/rooftop_kit.gd`) and the night (`night/night_kit.gd`) build their own meshes with the kit as they load.

## Decisions

- **One picture pass.** Ward surfaces write display-space colour. Godot forces alpha to 1 in the opaque pass, so each
  shape's 11-bit id is split: five bits and its kind in roughness (kept exactly in the normal buffer), six in the lowest
  bits of the colour. `WardPicture` draws sky, water, ink and fog from colour, depth and normals; `WardFinish` adds glow
  and rain. The mirror is a half-size viewport under the water, the sun's shadow map a viewport redrawn only when the sun
  or a mover moves, and the lamps' light a 48x32x52 volume filled by a compute shader.
- **Meshes are baked** from `world_v2/kit/` into reusable scenes, checked against the reference's vertices.
- **Look clock.** The game holds dusk at 18:00 and wakes you at 7:00. The look reads those as the reference's 19:25 and
  06:25, so players see the reference's dusk and dawn.
- **No physics bodies.** Home's walk map says where you can stand, and `NightMap` how far any point is from a wall. The tug's
  hull is one rounded shape that slides along what it touches.
- **`WardPainter`** gives anything added to the world (people, props) a material that takes its light and ink.
- **Outlines on people** (Settings, Display) is the one setting for characters. Off by default since ADR 0012.

## How to work on it

- `godot --headless --path . -s res://world_v2/tools/bake.gd` after changing `world_v2/kit/ward_city.gd` or what it draws with.
  Then `--import`. The city's seed and first id are where the reference's sequence had got to, so its towers stand as drawn there.
- `godot --headless --path . --import` after changing a `.glsl` or its `.glslinc` (touch the `.glsl`: includes aren't tracked).
- `world_v2/tools/check_meshes.gd` compares every vertex of the wheel, tram and airship with a dump of the reference's.
- Godot renders for real with `godot --path .`; `--headless` doesn't.

Performance target: Deck preset, 40 fps average and 33 fps 1% low at 1280x800 (`tools/perf_probe.tscn`).
