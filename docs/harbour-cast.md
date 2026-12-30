# Harbour cast and the 1974 restyle

Done and merged to `main` on 2026-12-23. Eight character models replaced the old cast, and the ward was restyled to match
them: the city was built in 1974; the tech was bolted on later. This is the record of who plays whom, how they're made and
what was decided. The rules to follow are in the [style guide](style-guide.md) and ADRs 0012 and 0013.

## Casting

| Who | Model | How | Keeps |
|---|---|---|---|
| The fisher | NeonAngler | Merge | Mustard jacket, teal scarf |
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
| Player | `HarbourCast.fisher` | Jacket dyed mustard, teal scarf |
| Rui, Hex, Pell, Bo | `HarbourCast.rui`, `hex`, `pell`, `bo` | Ladle and apron; visor and green streak; satchel and cap; radio and grey plaits |
| Ines, Yuki, Sefa | `HarbourLocals`, sewn by `HarbourTailor` with `HarbourPrints` | Shades and binoculars; scarf and koi feed; brimmed hat, noodles and chopsticks |
| Extras, two looks each | `HarbourCast.bystander` | Dyed clothes and hair |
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

The cast brought the project's first `Skeleton3D` and `AnimationPlayer`. There is still no `AnimationTree`, physics body or navmesh.

## Decisions and findings

- **Outlines (Toby, 2026-12-23):** the world keeps its ink; the characters lose theirs. "Outlines on people" is off by
  default. The ward was recoloured and relit, not replaced (ADR 0012).
- **The player (Toby, 2026-12-23):** NeonAngler, with a mustard jacket and teal scarf. No cap, and no rebuild of the raincoat.
- **Rui's arm (Toby, 2026-12-23):** TrawlerBoss keeps the mechanical arm, with a ladle locked into the wrist in place of the
  hook. It has to read as a ladle at a glance: an open, hollow bowl set at an angle to a long handle, not a ball on a stick.
- **Phase 2 (Toby, 2026-12-23):** casting and palette approved on a first slice: Rui, her stall and her shop.
- **Balance (Toby, 2026-12-23):** the 70s look is good, but the rest of the ward went closer to 50/50 with cyberpunk, up from
  the brief's 70/30. Rui's stall and shop were approved at the old balance. ADR 0013 records how.
- The ward draws itself (ADR 0011): Godot's lights, fog and `WorldEnvironment` do nothing there. The restyle happens in
  `world_v2/look/` and `world_v2/kit/`, then a re-bake.
- The period kit is `world_v2/kit/ward_period.gd`: fat lettering, stripes, awning, tins, bowls, tubs, globe lamps, telly,
  jukebox, clock, monitors, painted bands (`ribbon`)
  and the harbour mark.
- Rui stands on a duckboard behind the shop counter, 26 cm up, so she can be seen over it. Walk maps didn't change.
- A model's `stance` holds a pose over its idle clip and gives way to gestures; Rui's keeps the ladle up.
- **Feet and hands (phase 3):** `HarbourFigure.still` fades the model's idle clip out, so the limbs go exactly where the segments
  put them. The walk uses it for planted feet and the tug for the hand on the tiller. `HarbourFigure.grip` closes a hand round a bar.
- **Rebuilt, not re-dressed:** Ines, Yuki and Sefa are cut in code on the cast's 34 bones, so they move by the same rig. Their
  heads are `FigureKit`'s planed ones. Only the skeleton comes from a model.
- **Dye and repaint:** `HarbourFigure.dye` recolours one cloth in the shader and `repaint` recolours facets, so a second look
  needs no second file. Give the shader a `Vector4`: Godot makes a `Color` linear.
- Portraits now have their own skin colours in the film look, in place of bone.
- **Ties to the city:** cloth below about 20 cm is darkened as if wet, and everybody wears one enamel pin, a low sun over a wave
  (`HarbourProps.pin`, fixed on by `HarbourFigure.pin_on`). It is only a picture; it has no name in the game. The same mark is on Hex's crate and one of her
  screens, the market counter, the tide gauge and the estuary light.
- **Cost:** `HarbourFigure.gather` pours a body's plain surfaces into one, the prints are compressed, and held or worn things
  aren't drawn past 40 m.
- The probe's video memory is what the driver reserves, in steps of 128 MB, so it jumps between runs of the same build. Counted
  directly, phase 3 adds 9 MB of textures and 4 MB of buffers.
