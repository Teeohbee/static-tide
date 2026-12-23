# The named cast are rigid segments in a node tree, not skinned meshes

Status: accepted (2026-12-14); its choice against skinned meshes is superseded by [0012](0012-the-ward-is-1974-with-people-uninked.md), whose cast models are skinned (`HarbourFigure`). They are still posed through `FigureKit.SEGMENTS` and `FigurePose`.

Figures were solid sculptures: `FigureKit.emit()` bakes a pose into one merged mesh, so the fisher's walk was a two-frame flipbook and the named cast could only snap. They need to walk, turn, gesture and fish. Two ways to move them: a `Skeleton3D` with the mesh skinned to it, or rigid parts parented in a node tree with pivots at the joints.

We chose rigid segments. Skinning needs weights we'd have to generate in code. Rigid parts are built from the same meshes and are posed with plain node rotations that tests can read without a running scene.

## Consequences

- `FigureKit.make()` builds a tree of segments (`FigureKit.SEGMENTS`: pelvis, torso, head, upper arms, forearms, thighs, shins), each a `Node3D` at its joint holding its own meshes. The spec's pose is the rest: a segment at zero rotation draws exactly what `emit()` would (tested to 2 cm).
- `emit()` stays for crowds: one merged mesh per material, no per-figure nodes. Only the fisher and the named cast are segmented.
- Poses and clips are data in the nodeless `FigurePose` (`blend`, `sample`, `apply`). The walk cycle (G4), the fishing poses (G9), turning (G5) and gestures (G6) are built on it.
- Each segmented figure costs about a dozen small meshes and draw calls instead of two. That's fine for a handful of named figures; it is the reason crowds stay merged.
- The joints show at extreme angles, because the parts are rigid. Poses stay within what reads as a joint; if one needs more, it gets a cover part (a cuff, a knee pad), not skinning.
