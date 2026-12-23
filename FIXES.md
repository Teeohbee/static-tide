# Fixes: build and navigation pass

What was wrong with the ward's build, water, boat and prompts, where it was, and what was done. Every picture is the same
camera before (left) and after (right). Places are (x, height, z) in metres: north is -z, tower A is west of the gap, B
east, C north.

## The checks

    godot --headless --path . res://tools/ward_audit.tscn            # all fourteen, about 15 seconds
    godot --headless --path . res://tools/ward_audit.tscn -- drive   # only the ones named

| Check | Asks |
|---|---|
| `support` | Does everything drawn rest on, hang from or fix to something? Do cables end on something? |
| `doubled_faces` | Do two pieces share a face, and flicker? |
| `footing` | Everywhere you can walk: a floor, nothing in the way, a rail or wall at the edge |
| `people` | Does everyone stand on a floor, and not in the furniture? |
| `routes` | Main routes 2.5 hulls wide (7.85 m), side routes 1.75 (5.5 m), overhead and underwater included; room to turn at each end and junction |
| `gaps` | Any gap that looks passable and isn't? |
| `banks` | Does the collision match what's drawn to half a metre? |
| `drive` | Drives the tug along every route, both ways, both steering settings |
| `camera`, `camera_on_foot` | Is the lens inside anything, along every route and all over the decks? |
| `walk` | Walks from each mooring to every deck's middle and ends, door, ladder and person |
| `zones` | Can each spot be reached? Do any two lie on top of each other? |
| `approach_afloat`, `approach_on_foot` | Comes at everything there is to do from all round: is it offered, or one press of Next away? |

`tests/fast/test_ward_audit.gd` holds the ward to all of them, so a new prop that floats or blocks a way fails CI.

## The world

| # | Problem | Where | Cause | Fix |
|---|---|---|---|---|
| 1 | A container floating in the sky | (0, 60, 160) | Rui's shop room was parked in the air and always drawn | Drawn only while you're inside |
| 2 | Shop awnings, signs, lanterns and hanging goods held up by nothing | All shops, towers A, B, C | The shop piece had no posts or brackets | The piece now has them, so every shop does |
| 3 | Door lamps, patch sheets, drainpipe climbers, window boxes off the wall | All towers | The same, in each facade piece | Brackets, battens and fixings in the pieces |
| 4 | Solar panels hovering over the roofs | (-11, 25, -6), (10, 18, -7), (-13, 28, -40) | No legs | Legs |
| 5 | TEA, FIX, SOUP, LINE, nurse and roof signs in mid-air | The gap, (-7, 13, -5) and round it | No frames | Frames back to the wall or bridge |
| 6 | Strings of lamps and lines that end in the air | Nine ends, listed below | Ends placed by eye | Each ends on a post, hook or wall |
| 7 | Crane counterweight and hook loose; the turbine off its post | (8, 10, -28), (10, 20, -5) | Parts didn't meet | Joined |
| 8 | Landing stair: treads with no sides | (-7, 1, -2.3) | Only treads were built | Stringers and handrails |
| 9 | You walk through rails, crates, pots and piles | 50 places, listed below | The decks knew nothing of what stands on them | A map of what's in the way, baked from the drawn ward |
| 10 | Galleries and stairs with open drops | 13 places, listed below | Rails left off at the ends | Rails, with gates where there's a door |
| 11 | The crane bridge stopped short of tower C | (-5, 8, -38) | Built to the wrong length | A landing joins it to the wall |
| 12 | Bridge rails ran across tower A's doors | (-8, 8, -4), (-6, 14, -10) | Bridges meet the wall at an angle | A gate worked out from that angle |
| 13 | The ladder stood in the middle of Rui's gallery and cut off its end | (8, 5, -1) | Placed on the centre line | Against the inner side |
| 14 | Yuki and the courier filled galleries one person wide | (-6, 2, -6), (5, 5, -9) | Placed in the middle | At the ends |
| 15 | Lookout stair at 56 degrees with a hole at its foot | (1.8, 1, 25) | Squeezed between float and deck | Float moved out: 43 degrees, and a floor |
| 16 | The outfall grate stood alone in the water, draining nothing, and pinched the cut | (-16, 0, -20) | | Against tower A with a culvert behind it |
| 17 | One lookout rail post drawn twice | (-3, 3.4, 23.1) | Two rails each drew the corner | One does |

![sky](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/sky.jpg)
![shop](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/shop.jpg)
![panels](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/panels.jpg)
![jib](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/jib.jpg)
![stair](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/stair.jpg)
![enda](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/enda.jpg)
![endb](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/endb.jpg)
![doora](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/doora.jpg)
![high](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/high.jpg)
![cbridge](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/cbridge.jpg)
![lstair](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/lstair.jpg)
![outfall](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/outfall.jpg)

## The water

| Route | Kind | Narrowest before | Narrowest now | Needs |
|---|---|---|---|---|
| the gap | main | 5.3 m | 8.4 m | 7.9 m |
| south water | main | 17.5 m | 17.5 m | 7.9 m |
| west side | main | 18.9 m | 17.3 m | 7.9 m |
| east side | main | 16.3 m | 16.3 m | 7.9 m |
| under the crane bridge | main | something in the way | 11.3 m | 7.9 m |
| out to the floodgate | main | 20.2 m | 20.0 m | 7.9 m |
| out to the estuary | main | 24.0 m | 24.0 m | 7.9 m |
| round the back | main | 8.0 m | 12.0 m | 7.9 m |
| washline cut | side | something in the way | 6.0 m | 5.5 m |

"Before" is measured along today's lines through the old ward, so it says what stood where the tug now goes.

- **Clutter moved, no buildings:** the raft and its float, three buoys, the stone lantern, the skiff, the outfall, the edge of the map
  behind tower C (4 m north).
- **Too tight to pass, so closed:** a string of floats runs from the raft to the crane.
- **Collision and drawing disagreed** in 36 places (listed below), mostly balconies 0.6 m further out than the wall you hit.
  They now agree to half a metre everywhere. An unseen wall under the crane bridge is gone.

![channel](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/channel.jpg)
![top](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/top.jpg)

## The boat

- The hull is one smooth rounded shape. It slides along walls, and only a hard knock bounces it.
- It turns from a standstill, turns while reversing, and still carries its weight under way.
- Pushed against something for a second and going nowhere, it eases itself round the way you're pushing.
- The camera stood in tower A's window boxes, by gallery B and in the crane's mast in six places on the routes. It now
  slides off the wall and stops short of the mast.
- On foot, 11% of views were from inside an awning, washing or a truss. 1.4% now.

![cutcam](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/cutcam.jpg)
![rui](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/rui.jpg)
![gallerycam](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/gallerycam.jpg)

## Prompts and docking

| Crowded or unreachable | Was | Now |
|---|---|---|
| Rui and Hex from the water | A 9 m reach each, over the canal spot and the jetty | 7 m, and you have to face them |
| Neon Canal, Night Market, Raft Garden, Arcade, Floodgate and Estuary spots | Some too tight to lie at every heading | Moved to clear water; the tug can lie any way round |
| Raft Garden mooring | Across the channel, 0.8 m inside the float | Alongside, out of the channel |
| Ladder and Rui's door | A metre from the wrong prompt | Apart |

- One prompt at a time, naming the thing: "Talk to Hex", "Step ashore at Fuel Landing", "Fish at Neon Canal".
- It goes by where you face as well as how near, and holds on to its choice, so it doesn't flicker.
- An amber arrow and ring mark the target. LB (C on a keyboard, rebindable) moves to the next one.
- Docking works within 5.5 m, from either end, and glides the tug round and in.
- Hailing Rui for the last scene now puts the tug where the koi swim, so it's left out of that shot.

![canal](https://raw.githubusercontent.com/Teeohbee/static-tide/b64f669312b6c1defd29e13d35d2956e0d33bddd/docs/fixes/canal.jpg)

## Not fixed

- **The washline cut can't be turned round in halfway.** It's 6 m wide against a 5.5 m target, but a tug 8.8 m long needs more to
  spin. Both ends have room, and it reverses out. Wider means moving tower A or losing the raft garden.
- **Hex and the jetty share a landing.** Hex often isn't the first thing offered from the water: face Hex, or press Next.
- **1.4% of views on foot** still put the lens in something, all with the fisher's back to a wall under an awning.
- **Seen on one Mac only.** Not run on a Steam Deck, on Linux, or with a real controller in hand: the pad is tested through its actions.

## Everything the checks found in the old ward

<details><summary>Held up by nothing: 695</summary>

| What | Where |
|---|---|
| TowerA LAMP x11 | (-9.7, 4.2, -3.0) (-10.5, 7.1, 1.6) (-9.9, 7.0, 0.2) (-8.5, 10.2, -5.7) (-6.7, 10.1, -6.6) (-6.1, 10.0, -7.9) (-5.9, 16.2, -11.1) (-21.0, 22.0, -0.7) (-19.7, 22.0, -0.1) (-15.1, 22.0, 2.1) (-13.8, 22.0, 2.7) |
| TowerA CLOTH x11 | (-10.6, 7.5, 1.0) (-6.8, 10.5, -7.2) (-6.6, 10.5, -7.6) (-20.9, 22.5, -1.0) (-20.4, 22.5, -0.8) (-20.0, 22.5, -0.6) (-19.5, 22.5, -0.4) (-15.0, 22.5, 1.7) (-14.5, 22.5, 1.9) (-14.1, 22.5, 2.2) (-13.6, 22.5, 2.4) |
| TowerA WOOD x2 | (-9.9, 8.1, 1.1) (-6.1, 11.1, -7.1) |
| TowerA NEON x15 | (-10.2, 8.1, 2.1) (-10.2, 8.0, 2.0) (-10.0, 8.1, 1.6) (-10.0, 8.0, 1.5) (-9.8, 8.1, 1.1) (-9.8, 8.1, 1.1) (-9.6, 8.1, 0.6) (-9.6, 8.0, 0.6) (-9.3, 8.1, 0.1) (-6.2, 11.4, -6.6) (-6.2, 11.1, -6.6) (-6.0, 11.1, -7.0) (-6.0, 11.1, -7.0) (-5.8, 11.1, -7.5) (-5.7, 11.0, -7.5) |
| TowerA TANK x12 | (-10.2, 7.0, 1.1) (-10.1, 7.0, 0.9) (-10.0, 7.0, 0.7) (-6.4, 10.0, -7.0) (-6.3, 10.0, -7.2) (-6.2, 10.0, -7.5) (-20.6, 22.0, -0.4) (-20.3, 22.0, -0.3) (-20.1, 22.0, -0.2) (-14.7, 22.0, 2.4) (-14.4, 22.0, 2.5) (-14.2, 22.0, 2.6) |
| TowerA SHEET x3 | (-6.7, 9.5, -10.1) (-6.1, 9.3, -11.2) (-6.3, 10.3, -10.7) |
| TowerA PANEL x3 | (-11.6, 25.1, -4.7) (-10.9, 25.1, -6.0) (-10.3, 25.2, -7.4) |
| TowerB LEAF x2 | (6.0, 1.8, -8.5) (6.0, 2.0, -8.6) |
| TowerB LAMP x12 | (6.2, 7.2, -11.7) (6.6, 7.1, -7.1) (7.1, 7.0, -5.7) (9.3, 7.2, -3.3) (10.3, 10.2, -0.5) (7.2, 16.2, -8.9) (12.3, 7.1, 1.3) (13.7, 7.0, 0.8) (18.5, 7.1, -0.9) (19.8, 7.0, -1.4) (18.5, 10.1, -0.9) (19.8, 10.0, -1.4) |
| TowerB CLOTH x12 | (7.1, 7.5, -6.8) (7.3, 7.5, -6.3) (12.2, 7.5, 1.0) (12.6, 7.5, 0.8) (13.1, 7.5, 0.6) (13.6, 7.5, 0.5) (18.8, 7.5, -1.4) (19.2, 7.5, -1.6) (18.3, 10.5, -1.3) (18.8, 10.5, -1.4) (19.2, 10.5, -1.6) (19.7, 10.5, -1.8) |
| TowerB WOOD x4 | (6.5, 8.1, -6.3) (13.1, 8.1, 1.4) (19.2, 8.1, -0.8) (19.2, 11.1, -0.8) |
| TowerB NEON x24 | (6.1, 8.1, -7.2) (6.1, 8.2, -7.0) (6.2, 8.0, -6.9) (6.3, 8.1, -6.5) (6.3, 8.1, -6.5) (6.5, 8.3, -6.0) (6.5, 8.0, -6.0) (6.7, 8.1, -5.5) (12.4, 8.1, 1.8) (12.9, 8.1, 1.6) (13.4, 8.1, 1.4) (13.9, 8.1, 1.2) (18.5, 8.1, -0.5) (18.7, 8.0, -0.5) (19.0, 8.1, -0.7) (19.5, 8.1, -0.8) (20.0, 8.1, -1.0) (20.0, 8.1, -1.0) (18.3, 11.4, -0.4) (18.3, 11.1, -0.4) (18.8, 11.1, -0.6) (19.3, 11.1, -0.7) (19.8, 11.1, -0.9) (20.3, 11.1, -1.1) |
| TowerB TANK x12 | (6.7, 7.0, -6.6) (6.8, 7.0, -6.3) (6.9, 7.0, -6.1) (12.8, 7.0, 1.2) (13.1, 7.0, 1.1) (13.3, 7.0, 1.0) (19.0, 7.0, -1.0) (19.2, 7.0, -1.1) (19.4, 7.0, -1.2) (19.0, 10.0, -1.0) (19.2, 10.0, -1.1) (19.4, 10.0, -1.2) |
| TowerB PANEL | (10.2, 17.6, -6.5) |
| TowerB SHEET x3 | (15.1, 6.5, -1.3) (16.3, 6.3, -1.7) (15.8, 7.3, -1.5) |
| TowerB GLASS | (15.1, 6.6, -1.2) |
| TowerC CLOTH x6 | (-16.8, 10.5, -36.1) (-16.3, 10.5, -36.2) (-14.6, 19.5, -36.6) (-14.1, 19.5, -36.7) (-13.6, 19.5, -36.8) (-13.1, 19.5, -36.9) |
| TowerC LAMP x6 | (-17.2, 10.1, -35.7) (-15.8, 10.0, -36.0) (-6.2, 13.1, -38.0) (-4.8, 13.0, -38.3) (-14.4, 19.0, -36.3) (-13.0, 19.0, -36.6) |
| TowerC WOOD x3 | (-16.4, 11.1, -35.5) (-5.5, 14.1, -37.8) (-13.7, 20.1, -36.0) |
| TowerC NEON x20 | (-17.2, 11.1, -35.2) (-17.2, 11.1, -35.2) (-16.6, 11.1, -35.3) (-16.1, 11.1, -35.4) (-15.8, 11.1, -35.5) (-15.4, 11.1, -35.6) (-15.6, 11.1, -35.5) (-5.9, 14.1, -37.6) (-5.4, 14.1, -37.7) (-4.9, 14.1, -37.8) (-5.0, 14.1, -37.8) (-14.7, 20.1, -35.7) (-14.7, 20.0, -35.7) (-14.1, 20.1, -35.8) (-14.1, 19.9, -35.9) (-13.6, 20.1, -35.9) (-13.7, 20.1, -35.9) (-13.1, 20.1, -36.1) (-13.1, 20.0, -36.1) (-12.6, 20.1, -36.2) |
| TowerC TANK x9 | (-16.7, 10.0, -35.7) (-16.4, 10.0, -35.7) (-16.2, 10.0, -35.8) (-5.7, 13.0, -38.0) (-5.5, 13.0, -38.1) (-5.2, 13.0, -38.1) (-13.9, 19.0, -36.3) (-13.7, 19.0, -36.3) (-13.4, 19.0, -36.4) |
| TowerC PANEL x3 | (-14.7, 28.2, -39.9) (-13.2, 28.2, -40.2) (-11.8, 28.2, -40.5) |
| MainBridge WOOD | (1.4, 8.2, -2.5) |
| Lines CABLE | (-0.0, 17.3, -12.7) |
| WashingLine WOOD | (-3.9, 9.0, -2.4) |
| Landing WOOD x2 | (-9.3, 0.4, -2.6) (-2.1, 0.4, -2.1) |
| LandingStair WOOD x4 | (-7.3, 1.6, -2.5) (-7.1, 1.4, -2.3) (-6.7, 1.0, -2.0) (-6.5, 0.8, -1.8) |
| Signs NEON x17 | (-6.9, 13.0, -4.7) (-6.4, 13.0, -4.7) (-7.1, 13.5, -4.7) (-6.8, 13.5, -4.7) (5.6, 13.0, -4.4) (5.6, 13.0, -4.4) (5.7, 11.9, -4.4) (5.6, 10.7, -4.4) (5.6, 10.7, -4.4) (5.8, 9.7, -4.4) (6.5, 6.5, -2.4) (6.3, 7.1, -2.4) (6.6, 7.1, -2.4) (6.9, 7.1, -2.4) (2.3, 7.4, -2.0) (-5.4, 6.6, -8.4) (-9.5, 1.7, -38.4) |
| Signs WOOD | (5.8, 11.9, -4.6) |
| Signs METAL x3 | (2.3, 7.9, -2.1) (7.1, 17.1, -7.0) (9.1, 17.1, -7.0) |
| Signs SHEET | (-5.4, 6.6, -8.5) |
| Signs CABLE | (-6.3, 4.5, -4.8) |
| Signs LAMP x8 | (-8.0, 4.4, -1.1) (-7.5, 4.3, -2.2) (-7.0, 4.2, -3.2) (-6.5, 4.2, -4.3) (-6.0, 4.2, -5.4) (-5.5, 4.2, -6.4) (-5.0, 4.3, -7.5) (-4.6, 4.4, -8.6) |
| Crane METAL x2 | (6.5, 9.4, -28.2) (6.8, 9.4, -27.3) |
| Crane WALL | (8.5, 9.9, -28.4) |
| TowerANorth CLOTH x5 | (-6.7, 4.5, -13.7) (-15.5, 4.5, -17.8) (-16.0, 4.5, -18.0) (-9.6, 13.5, -15.1) (-10.1, 13.5, -15.3) |
| TowerANorth LAMP x6 | (-6.1, 4.1, -13.8) (-7.4, 4.0, -14.4) (-15.0, 4.1, -18.0) (-16.3, 4.0, -18.6) (-9.1, 13.1, -15.2) (-10.4, 13.0, -15.8) |
| TowerANorth WOOD x3 | (-6.6, 5.1, -14.5) (-15.4, 5.1, -18.6) (-9.5, 14.1, -15.8) |
| TowerANorth NEON x23 | (-5.6, 5.1, -14.1) (-5.6, 5.0, -14.1) (-6.1, 5.1, -14.3) (-6.2, 5.0, -14.4) (-6.6, 5.1, -14.6) (-6.5, 5.1, -14.5) (-7.1, 5.1, -14.8) (-7.1, 5.0, -14.8) (-7.6, 5.1, -15.0) (-14.9, 5.4, -18.5) (-14.9, 5.1, -18.5) (-15.4, 5.1, -18.7) (-15.4, 5.1, -18.7) (-15.9, 5.1, -18.9) (-15.9, 5.1, -18.9) (-8.6, 14.1, -15.5) (-8.8, 14.3, -15.6) (-8.9, 14.0, -15.6) (-9.3, 14.1, -15.8) (-9.3, 14.1, -15.8) (-9.8, 14.3, -16.1) (-9.8, 14.0, -16.0) (-10.3, 14.1, -16.3) |
| TowerANorth TANK x9 | (-6.5, 4.0, -14.1) (-6.8, 4.0, -14.2) (-7.0, 4.0, -14.3) (-15.4, 4.0, -18.3) (-15.6, 4.0, -18.4) (-15.8, 4.0, -18.5) (-9.5, 13.0, -15.5) (-9.7, 13.0, -15.6) (-9.9, 13.0, -15.7) |
| TowerANorth SHEET x6 | (-9.9, 6.5, -14.0) (-11.0, 6.3, -14.5) (-10.5, 7.3, -14.3) (-15.8, 21.5, -16.7) (-16.9, 21.3, -17.3) (-16.4, 22.3, -17.1) |
| TowerANorth GLASS | (-9.9, 6.6, -14.0) |
| TowerANorth LEAF x4 | (-16.8, 18.8, -18.1) (-16.7, 18.8, -18.3) (-17.1, 18.8, -18.4) (-16.9, 19.2, -17.8) |
| TowerABack CLOTH x16 | (-21.7, 4.5, -11.9) (-21.9, 4.5, -11.4) (-22.2, 4.5, -11.0) (-22.4, 4.5, -10.5) (-24.5, 4.5, -6.0) (-24.7, 4.5, -5.6) (-24.5, 7.5, -6.0) (-24.7, 7.5, -5.6) (-21.7, 10.5, -11.9) (-21.9, 10.5, -11.4) (-22.1, 10.5, -11.0) (-22.4, 10.5, -10.5) (-23.2, 13.5, -8.7) (-23.4, 13.5, -8.3) (-23.2, 19.5, -8.7) (-23.4, 19.5, -8.3) |
| TowerABack LAMP x12 | (-22.1, 4.1, -12.0) (-22.7, 4.0, -10.7) (-24.6, 4.1, -6.6) (-25.2, 4.0, -5.2) (-24.6, 7.1, -6.6) (-25.2, 7.0, -5.2) (-22.1, 10.1, -12.0) (-22.7, 10.0, -10.7) (-23.3, 13.1, -9.3) (-23.9, 13.0, -8.0) (-23.3, 19.0, -9.3) (-23.9, 19.0, -8.0) |
| TowerABack WOOD x6 | (-22.7, 5.1, -11.5) (-25.2, 5.1, -6.1) (-25.2, 8.1, -6.1) (-22.7, 11.1, -11.5) (-24.0, 14.1, -8.8) (-24.0, 20.1, -8.8) |
| TowerABack NEON x36 | (-22.5, 5.1, -12.3) (-22.7, 5.1, -11.8) (-22.9, 5.1, -11.3) (-23.1, 5.1, -10.8) (-25.0, 5.1, -6.8) (-25.0, 4.9, -6.7) (-25.2, 5.1, -6.4) (-25.5, 5.1, -5.9) (-25.7, 5.1, -5.4) (-25.7, 5.1, -5.4) (-24.9, 8.4, -7.1) (-24.9, 8.1, -7.1) (-25.1, 8.1, -6.6) (-25.3, 8.1, -6.1) (-25.6, 8.1, -5.6) (-25.8, 8.1, -5.1) (-22.5, 11.1, -12.3) (-22.4, 11.1, -12.3) (-22.7, 11.1, -11.8) (-22.9, 11.1, -11.3) (-23.1, 11.1, -11.0) (-23.2, 11.1, -10.6) (-23.1, 11.1, -10.8) (-23.8, 14.1, -9.3) (-24.1, 14.1, -8.8) (-24.3, 14.1, -8.4) (-24.3, 14.1, -8.4) (-23.6, 20.1, -9.8) (-23.6, 20.0, -9.8) (-23.8, 20.1, -9.3) (-23.9, 20.0, -9.2) (-24.1, 20.1, -8.8) (-24.1, 20.1, -8.9) (-24.3, 20.1, -8.3) (-24.3, 20.0, -8.3) (-24.5, 20.1, -7.9) |
| TowerABack TANK x18 | (-22.4, 4.0, -11.6) (-22.5, 4.0, -11.4) (-22.6, 4.0, -11.1) (-24.9, 4.0, -6.2) (-25.0, 4.0, -5.9) (-25.1, 4.0, -5.7) (-24.9, 7.0, -6.2) (-25.0, 7.0, -5.9) (-25.1, 7.0, -5.7) (-22.4, 10.0, -11.6) (-22.5, 10.0, -11.4) (-22.6, 10.0, -11.1) (-23.6, 13.0, -8.9) (-23.7, 13.0, -8.6) (-23.8, 13.0, -8.4) (-23.6, 19.0, -8.9) (-23.7, 19.0, -8.6) (-23.8, 19.0, -8.4) |
| TowerBNorth CLOTH x12 | (13.7, 4.5, -18.2) (13.2, 4.5, -18.0) (12.8, 4.5, -17.9) (12.3, 4.5, -17.7) (16.8, 13.5, -19.3) (16.3, 13.5, -19.2) (15.8, 13.5, -19.0) (15.4, 13.5, -18.8) (10.7, 13.5, -17.1) (10.2, 13.5, -16.9) (9.7, 13.5, -16.8) (9.2, 13.5, -16.6) |
| TowerBNorth LAMP x6 | (13.5, 4.1, -18.5) (12.2, 4.0, -18.0) (16.6, 13.1, -19.6) (15.2, 13.0, -19.1) (10.5, 13.1, -17.4) (9.1, 13.0, -16.9) |
| TowerBNorth WOOD x3 | (12.8, 5.1, -18.6) (15.8, 14.1, -19.7) (9.7, 14.1, -17.5) |
| TowerBNorth NEON x18 | (13.2, 5.4, -18.9) (13.2, 5.1, -18.9) (12.7, 5.1, -18.7) (12.8, 5.1, -18.7) (12.2, 5.1, -18.5) (12.2, 5.0, -18.5) (16.7, 14.1, -20.2) (16.5, 14.2, -20.1) (16.5, 14.0, -20.1) (16.0, 14.1, -19.9) (16.1, 14.1, -19.9) (15.5, 14.3, -19.7) (15.5, 14.0, -19.7) (15.0, 14.1, -19.6) (10.4, 14.1, -17.9) (9.9, 14.1, -17.7) (9.4, 14.1, -17.5) (8.9, 14.1, -17.3) |
| TowerBNorth TANK x9 | (13.0, 4.0, -18.4) (12.8, 4.0, -18.4) (12.6, 4.0, -18.3) (16.1, 13.0, -19.6) (15.9, 13.0, -19.5) (15.6, 13.0, -19.4) (10.0, 13.0, -17.3) (9.8, 13.0, -17.2) (9.5, 13.0, -17.2) |
| TowerBBack CLOTH x6 | (21.8, 4.5, -11.6) (21.7, 4.5, -12.1) (23.0, 7.5, -8.3) (22.9, 7.5, -8.8) (22.7, 7.5, -9.2) (22.5, 7.5, -9.7) |
| TowerBBack LAMP x4 | (22.3, 4.1, -11.3) (21.8, 4.0, -12.6) (23.3, 7.1, -8.5) (22.9, 7.0, -9.8) |
| TowerBBack WOOD x2 | (22.4, 5.1, -12.1) (23.5, 8.1, -9.3) |
| TowerBBack NEON x12 | (22.8, 5.1, -11.4) (22.8, 4.9, -11.5) (22.6, 5.1, -11.9) (22.4, 5.1, -12.4) (22.2, 5.1, -12.9) (22.3, 5.1, -12.8) (23.9, 8.4, -8.3) (23.9, 8.1, -8.3) (23.7, 8.1, -8.8) (23.6, 8.1, -9.3) (23.4, 8.1, -9.8) (23.2, 8.1, -10.3) |
| TowerBBack TANK x6 | (22.2, 4.0, -11.8) (22.2, 4.0, -12.0) (22.1, 4.0, -12.3) (23.3, 7.0, -9.0) (23.2, 7.0, -9.2) (23.1, 7.0, -9.4) |
| TowerCWest SHEET x6 | (-20.0, 3.5, -44.9) (-19.8, 3.3, -43.7) (-19.9, 4.3, -44.2) (-20.6, 24.5, -47.8) (-20.4, 24.3, -46.6) (-20.5, 25.3, -47.1) |
| TowerCWest GLASS x2 | (-20.0, 3.6, -44.9) (-20.7, 24.6, -47.8) |
| TowerCWest CLOTH x8 | (-20.5, 4.5, -42.0) (-20.4, 4.5, -41.5) (-20.3, 4.5, -41.0) (-20.2, 4.5, -40.5) (-19.8, 4.5, -38.6) (-19.7, 4.5, -38.1) (-20.4, 16.5, -41.5) (-20.3, 16.5, -41.0) |
| TowerCWest LAMP x6 | (-20.8, 4.1, -41.9) (-20.5, 4.0, -40.4) (-20.2, 4.1, -38.9) (-19.9, 4.0, -37.5) (-20.8, 16.0, -41.9) (-20.5, 16.0, -40.4) |
| TowerCWest WOOD x3 | (-21.1, 5.1, -41.1) (-20.5, 5.1, -38.2) (-21.1, 17.1, -41.1) |
| TowerCWest NEON x20 | (-21.3, 5.1, -41.9) (-21.3, 5.1, -41.9) (-21.2, 5.1, -41.3) (-21.1, 5.1, -40.8) (-21.0, 5.1, -40.5) (-21.0, 5.1, -40.1) (-21.0, 5.1, -40.3) (-20.7, 5.1, -38.6) (-20.5, 5.1, -38.1) (-20.4, 5.1, -37.6) (-20.4, 5.1, -37.7) (-21.4, 17.1, -42.1) (-21.4, 17.0, -42.1) (-21.3, 17.1, -41.6) (-21.2, 17.0, -41.5) (-21.2, 17.1, -41.1) (-21.2, 17.1, -41.1) (-21.0, 17.1, -40.5) (-21.0, 17.0, -40.5) (-20.9, 17.1, -40.0) |
| TowerCWest TANK x9 | (-20.8, 4.0, -41.3) (-20.8, 4.0, -41.1) (-20.7, 4.0, -40.9) (-20.2, 4.0, -38.4) (-20.2, 4.0, -38.2) (-20.1, 4.0, -37.9) (-20.8, 16.0, -41.3) (-20.8, 16.0, -41.1) (-20.7, 16.0, -40.9) |
| TowerCEast CLOTH x20 | (-5.4, 4.5, -50.3) (-5.5, 4.5, -50.8) (-4.1, 7.5, -43.9) (-4.2, 7.5, -44.4) (-4.3, 7.5, -44.9) (-4.4, 7.5, -45.4) (-4.8, 13.5, -47.4) (-4.9, 13.5, -47.9) (-5.4, 13.5, -50.3) (-5.5, 13.5, -50.8) (-5.4, 16.5, -50.3) (-5.5, 16.5, -50.8) (-3.4, 22.5, -41.0) (-3.5, 22.5, -41.5) (-3.7, 22.5, -42.0) (-3.8, 22.5, -42.5) (-4.7, 25.5, -46.9) (-4.8, 25.5, -47.4) (-4.9, 25.5, -47.9) (-5.0, 25.5, -48.3) |
| TowerCEast LAMP x14 | (-5.0, 4.1, -49.9) (-5.3, 4.0, -51.4) (-3.7, 7.1, -44.1) (-4.0, 7.0, -45.5) (-4.4, 13.1, -47.0) (-4.7, 13.0, -48.4) (-5.0, 13.1, -49.9) (-5.3, 13.0, -51.4) (-5.0, 16.0, -49.9) (-5.3, 16.0, -51.4) (-3.1, 22.0, -41.1) (-3.4, 22.0, -42.6) (-4.4, 25.0, -47.0) (-4.7, 25.0, -48.4) |
| TowerCEast WOOD x5 | (-4.8, 5.1, -50.7) (-3.5, 8.1, -44.8) (-4.1, 14.1, -47.8) (-4.8, 14.1, -50.7) (-4.8, 17.1, -50.7) |
| TowerCEast NEON x30 | (-4.6, 5.4, -50.2) (-4.6, 5.1, -50.2) (-4.7, 5.1, -50.7) (-4.7, 5.1, -50.7) (-4.8, 5.1, -51.2) (-4.8, 5.0, -51.3) (-3.2, 8.1, -43.9) (-3.2, 8.3, -44.1) (-3.3, 8.0, -44.2) (-3.4, 8.1, -44.6) (-3.4, 8.1, -44.6) (-3.5, 8.3, -45.1) (-3.5, 8.0, -45.1) (-3.6, 8.1, -45.6) (-3.9, 14.1, -47.0) (-4.0, 14.1, -47.5) (-4.1, 14.1, -48.1) (-4.2, 14.1, -48.6) (-4.5, 14.1, -50.0) (-4.5, 14.0, -50.1) (-4.6, 14.1, -50.5) (-4.7, 14.1, -51.0) (-4.8, 14.1, -51.5) (-4.8, 14.1, -51.5) (-4.5, 17.4, -49.7) (-4.5, 17.1, -49.7) (-4.6, 17.1, -50.2) (-4.7, 17.1, -50.8) (-4.8, 17.1, -51.2) (-4.9, 17.1, -51.8) |
| TowerCEast TANK x21 | (-5.0, 4.0, -50.4) (-5.0, 4.0, -50.7) (-5.1, 4.0, -50.9) (-3.7, 7.0, -44.6) (-3.8, 7.0, -44.8) (-3.8, 7.0, -45.1) (-4.4, 13.0, -47.5) (-4.4, 13.0, -47.8) (-4.5, 13.0, -48.0) (-5.0, 13.0, -50.4) (-5.0, 13.0, -50.7) (-5.1, 13.0, -50.9) (-5.0, 16.0, -50.4) (-5.0, 16.0, -50.7) (-5.1, 16.0, -50.9) (-3.1, 22.0, -41.6) (-3.2, 22.0, -41.9) (-3.2, 22.0, -42.1) (-4.4, 25.0, -47.5) (-4.4, 25.0, -47.8) (-4.5, 25.0, -48.0) |
| TowerCEast SHEET x3 | (-5.2, 9.5, -44.0) (-5.4, 9.3, -45.2) (-5.3, 10.3, -44.7) |
| TowerCEast GLASS | (-5.2, 9.6, -44.0) |
| TowerCBack CLOTH x24 | (-13.9, 4.5, -51.6) (-14.4, 4.5, -51.5) (-16.6, 4.5, -51.0) (-17.1, 4.5, -50.9) (-16.6, 7.5, -51.0) (-17.1, 7.5, -50.9) (-13.9, 16.5, -51.6) (-14.4, 16.5, -51.5) (-11.1, 19.5, -52.2) (-11.6, 19.5, -52.0) (-13.9, 19.5, -51.6) (-19.3, 19.5, -50.4) (-19.8, 19.5, -50.3) (-20.3, 19.5, -50.2) (-8.4, 22.5, -52.7) (-8.9, 22.5, -52.6) (-10.6, 25.5, -52.3) (-11.1, 25.5, -52.2) (-11.6, 25.5, -52.0) (-12.1, 25.5, -51.9) (-18.9, 25.5, -50.5) (-19.4, 25.5, -50.4) (-19.8, 25.5, -50.3) (-20.3, 25.5, -50.2) |
| TowerCBack LAMP x20 | (-13.5, 4.1, -52.0) (-14.9, 4.0, -51.7) (-16.2, 4.1, -51.4) (-17.7, 4.0, -51.1) (-16.2, 7.1, -51.4) (-17.7, 7.0, -51.1) (-13.5, 16.0, -52.0) (-14.9, 16.0, -51.7) (-10.8, 19.0, -52.6) (-12.2, 19.0, -52.3) (-13.5, 19.0, -52.0) (-14.9, 19.0, -51.7) (-19.0, 19.0, -50.8) (-20.4, 19.0, -50.5) (-8.0, 22.0, -53.2) (-9.4, 22.0, -52.9) (-10.8, 25.0, -52.6) (-12.2, 25.0, -52.3) (-19.0, 25.0, -50.8) (-20.4, 25.0, -50.5) |
| TowerCBack TANK x30 | (-14.0, 4.0, -52.0) (-14.3, 4.0, -51.9) (-14.5, 4.0, -51.9) (-16.8, 4.0, -51.4) (-17.0, 4.0, -51.4) (-17.2, 4.0, -51.3) (-16.8, 7.0, -51.4) (-17.0, 7.0, -51.4) (-17.2, 7.0, -51.3) (-14.0, 16.0, -52.0) (-14.3, 16.0, -51.9) (-14.5, 16.0, -51.9) (-11.3, 19.0, -52.6) (-11.5, 19.0, -52.5) (-11.8, 19.0, -52.5) (-14.0, 19.0, -52.0) (-14.3, 19.0, -51.9) (-14.5, 19.0, -51.9) (-19.5, 19.0, -50.8) (-19.7, 19.0, -50.8) (-20.0, 19.0, -50.7) (-8.5, 22.0, -53.2) (-8.8, 22.0, -53.1) (-9.0, 22.0, -53.1) (-11.3, 25.0, -52.6) (-11.5, 25.0, -52.5) (-11.8, 25.0, -52.5) (-19.5, 25.0, -50.8) (-19.7, 25.0, -50.8) (-20.0, 25.0, -50.7) |
| TowerCBack WOOD x4 | (-17.0, 5.1, -51.6) (-14.3, 17.1, -52.2) (-14.3, 20.1, -52.2) (-19.7, 20.1, -51.1) |
| TowerCBack NEON x20 | (-16.5, 5.1, -51.9) (-17.0, 5.1, -51.7) (-17.6, 5.1, -51.6) (-17.5, 5.1, -51.6) (-13.8, 17.4, -52.4) (-13.8, 17.1, -52.4) (-14.3, 17.1, -52.3) (-14.3, 17.1, -52.3) (-14.8, 17.1, -52.2) (-14.8, 17.1, -52.2) (-13.5, 20.1, -52.5) (-14.0, 20.1, -52.4) (-14.6, 20.1, -52.3) (-15.1, 20.1, -52.1) (-19.0, 20.1, -51.3) (-19.1, 20.0, -51.3) (-19.5, 20.1, -51.2) (-20.0, 20.1, -51.1) (-20.5, 20.1, -51.0) (-20.5, 20.1, -51.0) |
| Lookout METAL | (2.8, 2.9, 24.0) |
| Turbine SHEET x3 | (10.2, 20.9, -4.8) (9.7, 20.2, -4.8) (10.6, 20.2, -4.8) |
| Turbine METAL | (10.2, 20.4, -4.8) |
| MarkFloodgate SHEET | (18.5, 7.1, -53.0) |
| MarkEstuary METAL | (41.5, 2.1, -34.0) |
| MarkEstuary SHEET | (41.5, 4.6, -34.0) |

</details>

<details><summary>Ends in the air: 9</summary>

| What | Where |
|---|---|
| MainBridge x2 | (-8.7, 9.1, -3.3) (9.1, 8.9, -1.6) |
| Lines | (5.8, 17.6, -13.5) |
| Signs x4 | (-8.5, 4.7, -0.0) (-4.1, 4.6, -9.6) (3.9, 7.6, -11.7) (7.7, 7.5, -1.3) |
| Crane x2 | (-4.8, 2.3, -23.6) (-0.4, 5.8, -25.2) |

</details>

<details><summary>Underfoot: 64</summary>

| What | Where |
|---|---|
| open edge: 0.8 m drop | (-6.7, 0.8, -0.9) |
| open edge: 1.4 m drop | (-6.5, 1.4, -2.6) |
| open edge: 1.3 m drop | (-7.2, 1.3, -1.7) |
| walks through: LandingStair WOOD | (-7.2, 0.5, -1.6) |
| open edge: 1.6 m drop | (-6.8, 1.6, -2.8) |
| walks through: GalleryA METAL | (-7.4, 2.0, -2.6) |
| walks through: GalleryA WOOD | (-7.9, 0.5, -1.6) |
| walks through: GalleryA METAL | (-7.9, 0.5, -1.8) |
| walks through: TowerA SHEET | (-7.9, 2.0, -3.6) |
| walks through: TowerA WOOD | (-7.9, 2.0, -3.6) |
| walks through: TowerA GLASS | (-7.9, 2.0, -3.6) |
| walks through: Landing WOOD | (-8.2, 0.5, -1.3) |
| walks through: Landing TANK | (-8.4, 2.0, -1.3) |
| walks through: GalleryA METAL | (-6.9, 2.0, -4.3) |
| walks through: GalleryA METAL | (-8.4, 2.0, -1.1) |
| walks through: Doorsteps WOOD | (-8.9, 0.5, -2.1) |
| walks through: GalleryA SHEET | (-6.7, 2.0, -4.8) |
| walks through: TowerA SHEET | (-7.2, 2.0, -5.3) |
| walks through: TowerA WOOD | (-7.2, 2.0, -5.3) |
| walks through: MainBridge METAL | (-8.6, 8.1, -4.7) |
| walks through: HighBridge METAL | (-6.0, 14.1, -10.4) |
| walks through: HighBridge SHEET | (-6.0, 14.1, -10.4) |
| open edge: 8.1 m drop | (-7.7, 8.1, -4.7) |
| walks through: TowerA WOOD | (-8.8, 8.1, -4.4) |
| walks through: GalleryA METAL | (-9.2, 2.0, 0.4) |
| walks through: TowerA WOOD | (-6.3, 14.1, -9.6) |
| open edge: 2.0 m drop | (-9.9, 2.0, 1.1) |
| open edge: 8.1 m drop | (-9.0, 8.1, -3.7) |
| walks through: GalleryA METAL | (-5.9, 2.0, -6.6) |
| walks through: GalleryA SHEET | (-5.9, 2.0, -6.6) |
| walks through: MainBridge TANK | (-7.1, 8.0, -3.4) |
| walks through: GalleryA METAL | (-5.2, 2.0, -8.1) |
| walks through: GalleryA SHEET | (-5.2, 2.0, -8.1) |
| open edge: 2.0 m drop | (-4.4, 2.0, -10.8) |
| walks through: GalleryA METAL | (-4.2, 2.0, -10.4) |
| walks through: MainBridge WOOD | (0.9, 7.8, -2.7) |
| walks through: HighBridge METAL | (6.0, 14.1, -9.4) |
| walks through: TowerB WOOD | (6.5, 14.1, -10.1) |
| open edge: 14.1 m drop | (5.8, 14.1, -9.1) |
| open edge: 5.0 m drop | (5.2, 5.0, -12.8) |
| walks through: GalleryB METAL | (5.2, 5.0, -11.9) |
| walks through: GalleryB SHEET | (5.2, 5.0, -11.9) |
| open edge: 8.0 m drop | (9.6, 8.0, -0.5) |
| walks through: TowerB WOOD | (9.6, 8.0, -1.6) |
| walks through: MainBridge TANK | (5.9, 7.9, -2.9) |
| walks through: TowerB METAL | (8.8, 8.0, -2.6) |
| walks through: GalleryB METAL | (7.5, 5.0, -2.4) |
| walks through: GalleryB METAL | (4.7, 5.0, -10.1) |
| walks through: GalleryB SHEET | (8.0, 5.0, -3.9) |
| open edge: 5.0 m drop | (8.3, 5.0, -4.3) |
| walks through: GalleryB METAL | (7.8, 5.0, -4.1) |
| walks through: GalleryB METAL | (8.3, 5.0, -0.4) |
| walks through: TowerB TANK | (9.0, 5.0, -0.4) |
| open edge: 5.0 m drop | (8.5, 5.0, 0.3) |
| walks through: GalleryB METAL | (5.5, 5.0, -8.1) |
| walks through: TowerB WOOD | (7.3, 5.0, -5.1) |
| walks through: GalleryB METAL | (6.5, 5.0, -5.1) |
| walks through: GalleryB SHEET | (6.5, 5.0, -5.1) |
| walks through: TowerB WOOD | (6.2, 5.0, -7.6) |
| walks through: TowerB TANK | (6.5, 5.0, -7.6) |
| walks through: TowerB TANK | (7.3, 5.0, -5.4) |
| no floor: walks on air | (1.8, 1.0, 25.0) |
| walks through: Lookout WOOD | (1.8, 0.5, 24.8) |
| walks through: Lookout WOOD | (-1.8, 3.3, 22.8) |

</details>

<details><summary>Collision and drawing disagree: 36</summary>

| What | Where |
|---|---|
| sails through TowerCBack 0.6 m | (-11.375, -54.375) |
| sails through TowerCBack 0.7 m | (-14.375, -53.875) |
| sails through TowerCBack 0.7 m | (-18.375, -52.875) |
| sails through TowerCEast 0.6 m | (-4.375, -52.875) |
| sails through TowerCEast 0.6 m | (-4.375, -49.875) |
| sails through TowerCEast 0.6 m | (-2.875, -46.875) |
| sails through TowerCEast 0.8 m | (-2.875, -43.875) |
| sails through TowerCWest 0.6 m | (-22.875, -42.375) |
| sails through TowerCWest 0.7 m | (-20.875, -39.875) |
| sails through TowerCWest 0.8 m | (-21.875, -36.875) |
| sails through MarkEstuary 0.7 m | (40.625, -36.875) |
| sails through MarkEstuary 0.6 m | (43.625, -35.875) |
| sails through MarkEstuary 0.6 m | (38.625, -34.375) |
| sails through MarkEstuary 0.5 m | (42.125, -32.875) |
| sails through MarkDrain 0.5 m | (-14.375, -22.375) |
| sails through MarkDrain 0.5 m | (-19.375, -21.875) |
| sails through TowerBNorth 0.8 m | (13.125, -20.375) |
| sails through TowerANorth 0.7 m | (-16.375, -19.375) |
| sails through TowerANorth 0.7 m | (-13.375, -19.375) |
| sails through TowerBNorth 0.6 m | (9.125, -18.875) |
| sails through TowerBBack 0.5 m | (21.625, -17.375) |
| sails through TowerANorth 0.5 m | (-7.875, -16.375) |
| sails through TowerANorth 0.7 m | (-4.875, -15.375) |
| sails through TowerBBack 0.6 m | (21.625, -14.375) |
| sails through TowerABack 0.5 m | (-22.875, -13.875) |
| sails through TowerBBack 0.8 m | (24.125, -12.375) |
| sails through TowerABack 0.7 m | (-24.375, -10.875) |
| sails through TowerABack 0.7 m | (-25.875, -7.875) |
| sails through TowerBBack 0.5 m | (24.625, -7.375) |
| sails through TowerABack 0.6 m | (-27.375, -4.875) |
| sails through TowerB 0.5 m | (23.125, -2.375) |
| sails through TowerB 0.5 m | (20.625, -0.375) |
| sails through TowerB 0.6 m | (16.625, 0.125) |
| sails through MarkArcade 0.6 m | (-24.375, 0.625) |
| sails through MarkMarket 0.5 m | (25.125, 1.625) |
| sails through MarkArcade 0.9 m | (-21.875, 2.625) |

</details>

<details><summary>Shared faces: 0</summary>

| What | Where |
|---|---|

</details>

