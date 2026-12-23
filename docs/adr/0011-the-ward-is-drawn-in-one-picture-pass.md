# The ward is drawn in one picture pass

Status: accepted (2026-12-23)

The ward's look is ink lines, flat colour and drawn water, taken from the web demo in `reference/ward/`. Godot's own lights, sky, fog and reflections can't give it, so the ward doesn't use them.

Ward surfaces write finished display colour, unlit. Each shape also writes an id, split between roughness and the lowest bits of its colour because Godot forces alpha to 1 in the opaque pass. `WardPicture`, a compositor effect, draws sky, water, ink and fog from colour, depth, normals and ids. `WardFinish` adds glow and rain. Lamplight is a small volume filled by a compute shader. The mirror is one half-size extra view, and the sun's shadow map is drawn again only when something moves.

The alternative was standard materials with an outline shader on top. It would have been easier to extend, but lamplight, water and lines all read each other's results in the reference, and it wouldn't have matched.

What follows from it: Forward+ is required. Anything new in the ward needs a ward material, which `WardPainter` gives automatically. Lights and environments added to the scene do nothing. Transparent things draw over the picture without ink.
