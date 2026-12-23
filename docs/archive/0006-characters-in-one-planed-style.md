> **Outdated: this describes the old art style and must not be followed.** See the world and art direction note in `CLAUDE.md`.

# Characters follow one planed style, with no drawn features

Status: accepted (2026-12-18)

Figures were given small parts to make them read as drawn: eyes, brows and a mouth as dark panels on the face, and belts, buckles, toggles and pockets on the coat. On a handheld the faces read as cheap, and the small parts cost triangles on every figure in a crowd. The look we want is that of the reference stills: faces made of a few large flat planes, figures in close-cut silhouettes, and light doing the drawing.

We chose one style for every character:

- **Faces** are one closed mesh of hand-placed flat planes, about 35 facing the camera. Every polygon is truly flat. There are no drawn eyes, brows or mouth; the eyes are the shadow under the brow, and the light draws the rest.
- **Clothes** are slim, close-cut silhouettes made of a few large planes. Small parts are left out. A character whose profile needs one may have it, as a large plane rather than a cluster.
- **Telling characters apart** comes from silhouette, colour and, where it suits them, a signature prop. A prop is a guide, not a limit.
- **Hands** are big and blocky, with a fist round anything held.
- **Shading** is flat per face, with a slight colour drift per triangle. Painted shading is used only in large regions, never on folds or rings.
- **Light** carries the form: a hard key with the shadow side near black, and a rim to cut the edge out.
- **Budget:** 800 triangles per figure, as set by the Deck frame rate.

## Consequences

- This supersedes the drawn faces in the earlier figure work. The `Mouth` node and the eye and brow panels are removed. Speech shows as a small nod of the head on each voice blip, not a moving mouth.
- Props that are not features stay: glasses frames, visors and shades, where a character wears them.
- A head is defined as named points and polygons, so it can be checked: closed (every edge shared by two polygons) and flat (each polygon within a few millimetres of its plane).
- The change lands in steps. Heads come first, then coats and builds, then the named cast's own heads. Until a figure has its planed head, it wears the older head shape with no features, so some figures are briefly plainer than the baseline.
