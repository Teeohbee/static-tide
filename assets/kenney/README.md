# Kenney CC0 input glyphs

Input glyphs by Kenney (www.kenney.nl), released under Creative Commons Zero
(CC0 1.0): free for commercial use, no attribution required. `License.txt` is kept
beside the files. Only the glyph SVGs the prompts use are included.

| Folder | Kit | Version |
|---|---|---|
| `input-glyphs/` | Input Prompts (Steam Deck SVGs: A, B, X, Y, R2, options, both sticks, both d-pad axes) | 1.5A |

The d-pad glyphs keep 1.3's grey for the arms in use: 1.5A paints them red, which would stand out as a second
red on the prompts (the vertical one is the 1.3 file; the horizontal one is 1.5A recoloured #E73246 to #5A5A5A).

The input glyphs are white on clear: `PromptBar` modulates them to its text colour, and they
import at `svg/scale` 0.625 so they draw at their native 40 px. `ui/input_glyphs.gd` maps
prompt button labels to them; labels without a glyph keep the drawn one.
