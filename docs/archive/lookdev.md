> **Outdated: this describes the old world and must not be followed.** See the world and art direction note in `CLAUDE.md`.

# Look-dev: rain, puddles and neon

A standalone test scene for Static Tide's night look. The pieces the game uses now live in
`world/look/` (environment, rain, surfaces, water, neon, and the props kit and shaders); this
folder keeps the test scene, its set, the director and the look presets. Paths in the table
below under `environment/`, `rain/`, `surfaces/`, `water/` and `neon/` are in `world/look/`.

Open `lookdev/lookdev_rain_neon.tscn` and press F6, or:

    godot --path . res://lookdev/lookdev_rain_neon.tscn

| Key | |
|---|---|
| 1-4 / Space | Camera shots (third person, puddle close-up, wide canal, neon close-up) |
| R | Rain: heavy, off, light, medium |
| Q | Quality preset: High / Steam Deck |
| D | Camera drift on/off |
| H | Hide the help line |

Screenshots (slow under lavapipe, about 4 minutes for all four). `--look=retro|anime|noir` applies one of the art-direction mock-up filters:

    VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x800x24" \
      godot --path . --resolution 1280x800 res://lookdev/lookdev_rain_neon.tscn -- --capture=/tmp/shots [--deck] [--only=2] [--msaa]

## The pieces

| Path | What it is | How to plug it in |
|---|---|---|
| `environment/night_rain_environment.tscn` | `NightRainEnvironment`: WorldEnvironment (overcast city-glow sky, ACES, glow, SSR, SSAO, depth + volumetric fog), moonlight, rain, and the wet/dry weather values | Instance it once in the district. `rain` (0..1) sets the weather; surfaces dry out slowly when it stops. `quality` switches High / Steam Deck. |
| `environment/night_rain.tres` | The Environment on its own | Use directly if the district keeps its own lights. |
| `rain/rain.tscn` | `RainController`: GPU rain streaks that follow the camera, stop on roofs and ground through a height field, and spawn a splash where they land | Comes with the environment scene, or instance on its own. |
| `surfaces/wet_ground.gdshader` (`wet_pavers.tres`, `wet_asphalt.tres`) | World-space wet paving: darkens when wet, puddles that pool in low spots and paver grooves, rain ripples in standing water | Put on quays and docks. No textures or UVs needed. |
| `water/canal_water.gdshader` (`canal_water.tres`) | Opaque, glassy canal water for SSR neon reflections, gentle flow and rain rings | Alternative to `world/shaders/water.gdshader` to compare. |
| `surfaces/building_facade.gdshader` | Wet concrete blocks with lit / dark / blinded windows, varied per instance (`seed`) | Any box tower. |
| `surfaces/shopfront.gdshader` | Glowing shop window with shelves and mullions | A quad on the shop front. |
| `neon/neon_sign.gd` | `NeonSign`: text, tube frame, backboard, coloured light with a fog halo, hum or broken flicker | Add a Node3D with this script and set `text` and `color`. |
| `props/proc_mesh.gd` | `ProcMesh`: bevelled boxes, tubes along curves, hanging cables, a lofted boat hull, and a `Merger` that bakes parts into one mesh per material | Use from `world/ward_builder.gd` in place of plain `BoxMesh` to soften every edge. |
| `props/lookdev_set.gd` | The test canal built in code: buildings with ledges, framed windows, balconies, AC units, drainpipes, roof tanks, cables with lanterns, railings, clutter and the barge | A worked example of the kit; the ward can copy its building and barge functions. |
| `tools/build_lookdev.gd` | Regenerates the test scene and resources | `godot --headless --path . -s res://lookdev/tools/build_lookdev.gd` |

Weather-aware shaders share `surfaces/weather_common.gdshaderinc`. `NightRainEnvironment`
finds every material in the scene with `weather_rain` / `weather_wetness` uniforms and keeps
them in sync, so the project file needs no shader globals. Call `refresh_materials()` after
spawning new geometry.

## Findings worth carrying over

- **MSAA costs the reflections.** With the project's `msaa_3d` on, screen-space reflections
  mostly vanish from the canal and thin neon tubes resolve dim and washed out. The look-dev
  scene switches its own viewport to FXAA (pass `--msaa` to see the difference). For the
  ward, consider `anti_aliasing/quality/screen_space_aa=1` (FXAA) or TAA instead of MSAA.
- **Keep water normals calm.** Strong ripples or vertex swell break SSR into speckles. Rain on
  the canal reads better from splashes plus faint rings than from strong ripple normals.
- **Steam Deck preset:** volumetric fog at a 48x32 grid and 40 m, 32 SSR steps, no SSAO, 2 shadow
  splits, half the rain. Not yet profiled on hardware.
