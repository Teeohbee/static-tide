# Style guide

The city was built in 1974; the tech was bolted on later. Half and half: what's built or painted is 1974, what's powered is now.

## Colour

| Use | Colours (`WardPalette`) |
|---|---|
| Built and painted | Chocolate `wood2`, wood `wood`, mustard `cloth4`, burnt orange `sheet2`, avocado `sheet1`, oxblood `cloth2`, cream `cloth1` |
| Light on the ward | Sodium: `lamp`, `namber`, `ncream` |
| Powered things | Cyan `njade`, magenta `npink`, and `nred` for warnings |
| The city | Cyan and magenta over sodium, adverts in full colour, a violet night |

Each place has one main colour and one focal point; the table is in [harbour-cast.md](harbour-cast.md).

## Shape

- Fat, rounded and simple: tubes, globes, half-round tops, thick letters. Nothing thin unless it's wire or neon.
- Stripes come in threes, wide, in mustard, orange and oxblood or cream.
- Put one powered thing on each period piece, not five. Some screens are dead and some tubes fail.
- Signs say what a place does. Brands are invented. Check a new name against story text that points to it.
- The harbour mark, a low sun over a wave, ties people to places. It's a picture and has no name.

## People

- Printed cloth, flat facets, no faces, no outlines. The world keeps its ink.
- Never one model for two named people. Each keeps their role, age, build and one thing you'd know them by.
- Wet hems below 20 cm and the enamel pin on everybody.
- Hands close round what they hold (`HarbourFigure.grip`).

## Where things are made

| Thing | File |
|---|---|
| Colours, and the light by the hour | `world_v2/kit/ward_palette.gd`, `world_v2/look/ward_hour.gd` |
| Period pieces and the harbour mark | `world_v2/kit/ward_period.gd` |
| Fishing spots | `world_v2/kit/ward_marks.gd` |
| Home's small things, and what moves there | `home/home_props.gd`, `home/home_life.gd` |
| What shows above the water round Home | `home/sunken_sea.gd` |
| People, and what they hold | `HarbourCast`, `HarbourLocals`, `HarbourProps` |

## Rules that bite

- New shapes in `WardPlan` and `WardKit` go inside `add_on`, and a replaced piece still runs under `mute`, or everything built after it shifts.
- Bake after any change to the kit, then run `test_ward_audit`: nothing floats, no two faces share a plane, no deck is blocked.
- Lamplight only reaches between the towers. Further out, a thing seen at night must be lit itself.
- `Role.WALL` turns to dark slime near the waterline, up to about 1.7 m. Home's floor is at 1.3 m, so paint floors and furniture there with another role.
- The water round Home is about 16 m deep: only the tops of tall things show.
- No pixelation, dithering or vertex jitter.
- Rui's stall and shop are finished. Leave them.
