# Kenney CC0 kits

Models and input glyphs by Kenney (www.kenney.nl), released under Creative Commons Zero
(CC0 1.0): free for commercial use, no attribution required. Each kit's `License.txt` is
kept beside its files. Only the GLB models and their textures are included, and only the
glyph SVGs the prompts use.

| Folder | Kit | Version |
|---|---|---|
| `city-commercial/` | City Kit Commercial | 2.1 |
| `city-industrial/` | City Kit Industrial | 2.0 |
| `retro-urban/` | Retro Urban Kit | 2.0 |
| `watercraft/` | Watercraft Kit | 2.1 |
| `input-glyphs/` | Input Prompts (Steam Deck SVGs: A, B, X, Y, R2, options, both sticks, both d-pad axes) | 1.5A |

The d-pad glyphs keep 1.3's grey for the arms in use: 1.5A paints them red, which would stand out as a second
red on the prompts (the vertical one is the 1.3 file; the horizontal one is 1.5A recoloured #E73246 to #5A5A5A).

At night, use `KenneyKit.spawn()` (`world/look/props/kenney_kit.gd`): it swaps the models'
materials for `world/look/props/kenney_night.gdshader`, which darkens and wets the colour map
and lights the window glass with random room lights. City kit buildings read as ~3 m
storeys at scale 7.5; boats are close to 1:1.

The input glyphs are white on clear: `PromptBar` modulates them to its text colour, and they
import at `svg/scale` 0.625 so they draw at their native 40 px. `ui/input_glyphs.gd` maps
prompt button labels to them; labels without a glyph keep the drawn one.
