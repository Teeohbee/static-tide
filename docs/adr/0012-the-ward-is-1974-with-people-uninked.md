# The ward is 1974 under ink, and its people go without

Status: accepted (2026-12-23), amended by 0013. Builds on 0011, which still describes how the ward is drawn. Supersedes [0005](../archive/0005-segmented-figures.md), which built the cast from rigid parts.

The eight harbour cast models set the visual standard: printed cloth, planed faces, no outlines. The ward moves towards them. It keeps the one picture pass and its ink, recoloured: brown lines for navy, and a base of chocolate, mustard, avocado, burnt orange, cream and oxblood under sodium light, with cyan, magenta and acid green only as small accents. "Outlines on people" is off by default and stays in the settings.

The alternatives were to outline the cast too, which fought their prints, or to redraw the ward with Godot's lights and materials, which would have thrown away the water, lamplight and frame time that 0011 bought.

What follows from it: `reference/ward/` is the source of truth for how the ward is built and drawn, no longer for its colour. Colours live in `WardPalette` and `WardHour`; period pieces to dress a place with live in `WardPeriod`. Cast models wear `ward_cloth.gdshader`, which reads their prints under the ward's lamplight. Baked parts must be baked again after any change to the kit or palette.

Cast models are skinned (`HarbourFigure`), but still posed as 0005 set out: `FigureKit.SEGMENTS` names the joints, poses and clips are data in the nodeless `FigurePose`, and the skeleton follows a tree of plain nodes that tests can read. Only tools and tests still build the rigid figures.
