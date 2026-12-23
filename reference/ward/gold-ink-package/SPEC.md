# Gold ink: rebuild spec

A flooded housing ward facing a rich city across the water. Plain flat shapes, a navy pen line, and lamplight that turns the line gold.

**What is in this package**

- `SPEC.md`: this file.
- `layout.json`: every object, light and window bay with exact positions. Read it with a script rather than by hand.
- `screenshots/wide`: the main view at dawn, midday, dusk and night, dry and in rain. Match these.
- `screenshots/phone`: the same eight in a tall shape, for extra reference. The game isn't for phones.
- `screenshots/views`: side, above and water views. Camera positions are in section 2.
- `source/`: the browser version these numbers come from. If this file and the source disagree, trust the source.

**To run the source:** open a terminal in `source`, run `python3 -m http.server 8000`, and go to `http://localhost:8000`. It works offline. In the browser console, `__ward.set(19.25, 1)` jumps to dusk in rain, and `__eye = [x, y, z, yaw, pitch]` puts the camera anywhere.

## 1. The rules

Keep these even if every number changes.

1. **The ward is the warmest thing on screen.** City light is vast, cool and in sync. Ward light is small, warm, mismatched and made by hand.
2. **Gold marks people and what they look after.** Only the outer edge of solid things near a lamp turns gold: the boat, people, plants, balconies, washing, shops. Railings, posts, struts and cables never do.
3. **Light comes in clean steps.** No gradients on ward surfaces. A wall is in sun or it isn't, and lamplight falls in three hard-edged rings.
4. **Surfaces are plain.** No texture. Colour comes from paint, cloth and plants.
5. **Every sign has a job.** If you can't say who it helps, leave it out.
6. **City light fades before it reaches the ward.** The ward's own light is what lies on its water.
7. **There is no way across.** No bridge, boat, ladder or landing on the city side.
8. **It is lived in, not ruined.** Washing out, pots watered, repairs neat. Something green on every ledge.
9. **The machines below are never explained.** Their lights stay on at every hour.

## 2. Space and cameras

- Units are metres. **y** is up, the water surface is **y = 0**, and **-z** points at the city. These axes match Godot.
- A storey is 3 m. Floor *k* sits at y = 3k - 0.9, so the waterline cuts through a storey and never lines up with a floor.
- Floors 0 and below are drowned. Tower A goes down to y = -24, eight storeys.

**Main camera:** position (0, 6, 22), looking along -z.

| Screen | Vertical field of view | Pitch |
|---|---|---|
| Wide, 16:9 (the game) | 56.7° | +0.018 rad |
| Tall, 390 × 844 (reference only) | 77.3° | -0.052 rad |

Dragging turns the view up to ±0.24 rad sideways, and from -0.20 to +0.17 rad up and down.

**Cameras for `screenshots/views`** (vertical field of view 56.7°)

| Files | Position | Yaw | Pitch |
|---|---|---|---|
| side-right | 23, 8.5, 24 | 0.66 | 0.02 |
| side-left | -34, 11, 22 | -0.95 | -0.05 |
| above-front | 1, 37, 21 | 0.02 | -0.92 |
| above-corner | 24, 34, 20 | 0.74 | -0.72 |
| above-plan | 1, 80, -14 | 0 | -1.571 |
| water-at-the-boat | 4.2, 1.2, 11 | 0.22 | 0.10 |
| water-facing-the-city | 1.2, 1.3, -19 | -0.05 | 0.20 |

## 3. Layout

`layout.json` holds 7,089 objects and 198 lights. Rotations are quaternions in x, y, z, w order. Tubes and cables are given by their end points. A cable hangs at `y = straight line - 4 × sag × t × (1 - t)`.

| Part | Objects | Coordinates |
|---|---|---|
| tower A, body | 1 | world |
| tower A, gap face | 880 | world |
| tower A, roof | 52 | world |
| tower A, front face | 649 | world |
| tower B, body | 1 | world |
| tower B, gap face | 702 | world |
| tower B, roof | 57 | world |
| tower B, front face | 398 | world |
| tower C, body | 1 | world |
| tower C, front face | 1030 | world |
| tower C, roof | 27 | world |
| main bridge | 137 | world |
| between the towers | 214 | world |
| high bridge | 72 | world |
| gallery on tower A | 80 | world |
| gallery on tower B | 68 | world |
| ladders | 26 | world |
| bridge to the crane | 66 | world |
| signs and coloured lights | 94 | world |
| crane | 202 | world |
| city | 1981 | world |
| tug | 207 | local, see `placement` |
| underwater carriage | 6 | local, see `placement` |
| underwater fan | 6 | local, see `placement` |
| wind turbine | 4 | local, see `placement` |
| big wheel | 114 | local, see `placement` |
| tram | 8 | local, see `placement` |
| airship | 6 | local, see `placement` |

### Towers

The two near towers turn towards each other, so both gap faces can be seen from the walkway.

| | Tower A (left) | Tower B (right) | Tower C (behind) |
|---|---|---|---|
| Size, width × depth | 15 × 13 | 15 × 13 | 14 × 12 |
| Roof height | 24 | 16.5 | 27 |
| Bottom | -24 | -24 | -24 |
| Turn about y | 65° | -70° | 12° |
| Main face runs from | (-12.3, 1.6) | (5.8, -14.0) | (-18.2, -37.1) |
| to (x, z) | (-5.96, -12.0) | (10.93, 0.10) | (-4.51, -40.0) |

- **The gap** is 23 m wide at the front, 19.5 m where the main bridge crosses, and 11.8 m at the back.
- **Roofs:** each has a 0.7 m parapet, water tanks on stands, solar panels, masts and planters. Towers B and C also have a hut. A small wind turbine turns above tower B.

### Window bays

Each bay is about 3 m wide. ● means the window can light up; an unmarked window stays dark. In `layout.json` the same mark is `*`. Front-door windows and shops also have lamps of their own, whether marked or not.

Bay 0 is the left-hand bay as you look at the face.

**Tower A, gap face**

| Floor (y of floor) | Bay 0 | Bay 1 | Bay 2 | Bay 3 | Bay 4 |
|---|---|---|---|---|---|
| 7 (20.1 m) | water tank | laundry | laundry ● | window | patched wall |
| 6 (17.1 m) | garden balcony | laundry ● | window | water tank | garden balcony ● |
| 5 (14.1 m) | window | laundry | garden balcony | boxed-in balcony ● | front-door window ● |
| 4 (11.1 m) | boxed-in balcony ● | garden balcony | boxed-in balcony | garden balcony | window |
| 3 (8.1 m) | garden balcony ● | window | front-door window | shop ● | patched wall |
| 2 (5.1 m) | shop ● | boxed-in balcony | garden balcony | laundry | boxed-in balcony ● |
| 1 (2.1 m) | water tank ● | front-door window ● | boxed-in balcony | window ● | garden balcony |

**Tower A, front face**

| Floor (y of floor) | Bay 0 | Bay 1 | Bay 2 | Bay 3 |
|---|---|---|---|---|
| 7 (20.1 m) | window | shop | window | shop |
| 6 (17.1 m) | garden balcony | garden balcony | garden balcony ● | water tank |
| 5 (14.1 m) | laundry ● | patched wall | window | window ● |
| 4 (11.1 m) | garden balcony ● | window | boxed-in balcony | boxed-in balcony |
| 3 (8.1 m) | water tank | window | garden balcony | boxed-in balcony ● |
| 2 (5.1 m) | garden balcony | boxed-in balcony | window | window ● |
| 1 (2.1 m) | laundry ● | patched wall | water tank ● | window ● |

**Tower B, gap face**

| Floor (y of floor) | Bay 0 | Bay 1 | Bay 2 | Bay 3 | Bay 4 |
|---|---|---|---|---|---|
| 5 (14.1 m) | boxed-in balcony | front-door window | laundry ● | garden balcony ● | garden balcony |
| 4 (11.1 m) | laundry ● | garden balcony ● | boxed-in balcony | boxed-in balcony | garden balcony ● |
| 3 (8.1 m) | garden balcony | boxed-in balcony ● | garden balcony ● | water tank ● | front-door window |
| 2 (5.1 m) | front-door window ● | window | shop ● | front-door window ● | garden balcony |
| 1 (2.1 m) | boxed-in balcony ● | garden balcony | window | boxed-in balcony | laundry ● |

**Tower B, front face**

| Floor (y of floor) | Bay 0 | Bay 1 | Bay 2 | Bay 3 |
|---|---|---|---|---|
| 5 (14.1 m) | garden balcony | boxed-in balcony ● | laundry | window ● |
| 4 (11.1 m) | window | laundry | window | water tank ● |
| 3 (8.1 m) | window ● | patched wall ● | shop | boxed-in balcony |
| 2 (5.1 m) | shop | patched wall | shop | laundry |
| 1 (2.1 m) | laundry ● | boxed-in balcony | window | boxed-in balcony |

**Tower C, front face**

| Floor (y of floor) | Bay 0 | Bay 1 | Bay 2 | Bay 3 | Bay 4 |
|---|---|---|---|---|---|
| 8 (23.1 m) | window ● | laundry | garden balcony ● | laundry ● | garden balcony |
| 7 (20.1 m) | water tank ● | window | garden balcony | laundry | laundry ● |
| 6 (17.1 m) | window ● | shop ● | laundry | garden balcony | boxed-in balcony |
| 5 (14.1 m) | water tank ● | patched wall | laundry ● | boxed-in balcony | garden balcony |
| 4 (11.1 m) | garden balcony | patched wall ● | water tank | water tank | shop ● |
| 3 (8.1 m) | shop | window ● | boxed-in balcony ● | laundry | window ● |
| 2 (5.1 m) | boxed-in balcony ● | garden balcony ● | garden balcony ● | garden balcony ● | window ● |
| 1 (2.1 m) | water tank ● | patched wall | window | window ● | garden balcony ● |

### Walkways and landing

Decks are built in bays of about 2.1 m, each from different salvage: planks, sheet or panel. Rails are 1.02 m high.

| Walkway | From | To | Width | Sag |
|---|---|---|---|---|
| Main bridge | -8.71, 8.1, -3.98 | 9.07, 8.0, -2.24 | 1.35 | 0.28 |
| High bridge | -6.48, 14.1, -9.82 | 6.81, 14.1, -9.87 | 1.2 | 0.5 |
| Gallery on tower A | -9.99, 2.0, 1.13 | -4.41, 2.0, -10.83 | 1.15 | 0 |
| Gallery on tower B | 4.22, 5.0, -12.79 | 8.94, 5.0, 0.18 | 1.1 | 0 |
| Bridge to the crane | -5.2, 4.6, -38.0 | 3.4, 4.4, -27.4 | 1.2 | 0.35 |

- **Main bridge:** a truss hangs 0.95 m below the deck. The near side has a rope instead of a rail, so the person on it reads clearly.
- **Floating landing:** centred at (-5.7, 0.44, -2.3), 7.7 m long and 3 m wide, on eight drums, held by three piles.
- **Ladders:** two, on tower B's side. One joins its gallery to the main bridge, the other goes down into the water.

### People, boat and crane

- **Person on the main bridge:** feet at (0.35, 8.0, -2.4), 2.1 m tall, facing left with both arms up, pegging out washing. Red coat.
- **Tug, MAVIS:** an 8.4 m hull, about 3 m wide, 5.6 m from water to masthead. Moored at (0.75, 0, -1.5), turned -0.5 rad so her bow points right and towards the camera. The wheelhouse is too tall and leans by 0.035 rad on purpose.
- **Skipper:** on the foredeck, 2.1 m tall without the hat, one boot on the bulwark, leaning on a 2.8 m boathook. Yellow coat, wide hat.
- **Crane:** mast at (4.6, -27), turned 0.35 rad and leaning 0.13 rad. The mast is 28 m long, with only its top 8 m dry. The jib is 17 m long and droops left into the water.
- **Channel floats:** red at (-2.7, -17) and (2.6, -31), jade at (6.0, -18.5). Boats keep between the colours.

**Clearances for steering:** the main bridge truss clears the water by about 6.8 m, so the 5.6 m tug passes under it. The bridge to the crane clears it by about 4 m, so **the tug can't pass there** unless you raise that bridge or hinge the mast.

### Below the water

- A drowned block sits in the gap, centred at (0.6, -2), 13 × 16 m, with its roof at y = -6.1. One of its three skylights is lit.
- A lit carriage (3.4 × 1.3 × 1.3 m) crosses at y = -7.6, z = 9.4. It runs from x = -20 to 20 at 0.55 m/s, then starts again.
- A five-bladed fan turns at 0.45 rad/s at (-3.6, -5.1, 5.4).

## 4. Shape rules

- **Wobble:** most ward boxes tilt up to ±0.0125 rad at random (already in `layout.json`), and their corners move up to ±0.02 m (not in it, so add it). City shapes get neither. That contrast matters.
- **Thickness:** solid tubes are drawn 1.28 times their nominal radius. Thin parts and neon aren't. `layout.json` already includes this.
- **Plants:** clumps of four lumpy, low-detail ellipsoids.
- **People:** tapered limbs with round ends, limbs 1.18 times and height 1.12 times natural size, so they read at 25 m.
- **Budget:** about 177,000 triangles in the whole scene, of which the tug is 5,900.

## 5. Palette

These are the painted colours before any light. They are display (sRGB) values.

**Buildings**

| Name | Colour | Used for |
|---|---|---|
| `wallA` | `#f2b08c` | Tower A walls |
| `wallB` | `#f4d9a8` | Tower B walls |
| `wallC` | `#d99690` | Tower C walls, drowned skylight frames |
| `slab` | `#ffe6bc` | Floor bands, balcony slabs, parapets |
| `frame` | `#fff0d0` | Window and door frames |
| `glass` | `#3f6f8f` | Unlit panes (drawn as `#334d6b`, see Materials) |
| `lit` | `#ffe9a0` | Lit panes |

**Repairs and structure**

| Name | Colour | Used for |
|---|---|---|
| `sheet1` | `#4fae9e` | Teal sheet |
| `sheet2` | `#dd5a40` | Red sheet |
| `sheet3` | `#f2b844` | Yellow sheet |
| `rust` | `#a85240` | Struts, truss, pipes, roof caps |
| `steel` | `#7f8fa8` | Rails, pipes |
| `wood` | `#d08a50` | Planks |
| `wood2` | `#96583a` | Dark planks, posts |
| `cable` | `#3a2a48` | Overhead cables |
| `rope` | `#c8b48a` | Washing lines, rope |
| `panel` | `#25437c` | Solar panels |
| `nboard` | `#33262f` | Backing board behind neon |
| `crane` | `#f6bf2e` | Crane lattice |
| `crane2` | `#d98f26` | Crane cab |

**Cloth and awnings**

| Name | Colour | Used for |
|---|---|---|
| `cloth1` | `#fff6e4` | Cream |
| `cloth2` | `#ee5a4a` | Red |
| `cloth3` | `#5aa0d8` | Blue |
| `cloth4` | `#ffd04a` | Yellow |
| `cloth5` | `#7d9a6a` | Green |
| `tarp1` | `#2f9aa8` | Teal tarp |
| `tarp2` | `#f09a3e` | Orange tarp |

**Living things**

| Name | Colour | Used for |
|---|---|---|
| `leaf1` | `#3a8a62` | Dark leaf |
| `leaf2` | `#6fb060` | Light leaf |
| `pot` | `#a8623e` | Pots |
| `skin` | `#a8704c` | Skin |
| `hair` | `#2a2224` | Hair |
| `coat1` | `#ffce3a` | Skipper, coat |
| `trous1` | `#30507a` | Skipper, trousers |
| `coat2` | `#d8344a` | Person at the washing line, coat |
| `trous2` | `#2b4c86` | Person at the washing line, trousers |

**Water tanks and the tug**

| Name | Colour | Used for |
|---|---|---|
| `tank` | `#3b86b8` | Blue tank |
| `tank2` | `#fff2d0` | Cream tank |
| `hull` | `#e2452f` | Tug red |
| `hull2` | `#28486b` | Tug below the waterline |
| `cabin` | `#fff0c4` | Wheelhouse, bulwark |
| `cabin2` | `#2fa39a` | Wheelhouse roof, doors |
| `funnel` | `#e0a030` | Portholes, horn, skipper's hat |
| `rubber` | `#2c2c2e` | Tyres, boots |
| `deep` | `#5a6a6a` | Drowned machinery |

**Ward light**

| Name | Colour | Used for |
|---|---|---|
| `lamp` | `#ffd88a` | Plain bulbs |
| `nred` | `#ff5a48` | Red |
| `namber` | `#ffb03a` | Amber, and the glow of every lit pane |
| `npink` | `#ff86a8` | Pink |
| `njade` | `#58e0a4` | Jade |
| `ncream` | `#ffe6b8` | Cream |
| `nsalv` | `#c4ecff` | Salvaged city tube, the ward's only borrowed light |

**City**

| Name | Colour | Used for |
|---|---|---|
| `city` | `#fdfcf8` | Tower body 1 |
| `city2` | `#f3f2f6` | Tower body 2 |
| `cwhite` | `#f6f8fb` | Sea wall, viaduct, trams, wheel, airship |
| `cstrip` | `#e6fbff` | Light strips |
| `cgreen` | `#7fc48f` | Clipped trees, roof gardens |

**City crowd clothes:** `#33405e`, `#8a6048`, `#9fe0ff`, `#b6f0d0`, `#c9b6ff`, `#ff8f7a`, `#ffb7c8`, `#ffe08a`, `#ffffff`

**Ink**

| Ink | Colour | When |
|---|---|---|
| Navy, night | `#060d1b` | The default after dark |
| Navy, day | `#1a1c4a` | The default by day |
| Own colour, day | paint² × (0.62, 0.50, 0.56) + (0.05, 0.02, 0.06) | Mixed in 30% by day, up to 85% in direct sun |
| Gold | `#ffb345`, tinted 30% by the nearest lamp, × 1.1 + 0.04 | Beside a lamp |
| Copper | gold × (0.50, 0.40, 0.42) | Near a lamp, or on pale walls |

## 6. Materials

> **Colour space, read this first.** All the lighting sums here use display (sRGB) values, not linear ones. Godot's 3D shaders work in linear. To match, use **unshaded** materials, do the sums on the raw values from this file, and convert to linear only at the very end. Don't mark these uniforms `source_color`. Set the tonemapper to Linear. If you use Godot's own lights instead, treat every number here as a starting point to match by eye.

**Every ward surface**, in this order:

1. **Ambient:** flat, level faces take the "facing up" colour, faces mostly ±x take "facing down", and faces mostly ±z take the halfway mix.
2. **Sun:** if the surface faces the sun (N·L > 0.10) and isn't in shadow, add the sun colour × 1.1. All or nothing.
3. Multiply the sum by the paint colour.
4. **Lamplight**, from the light volume in section 7. Take the brightest channel. If the surface faces well away from the light (N·L below -0.25), multiply it by 0.35. Then add paint × lamp colour × (1.1, 0.95, 0.8) × an amount:

| Brightness above | Amount |
|---|---|
| 0.20 | 0.18 |
| 0.46 | 0.45 |
| 1.00 | 0.81 |

   The lamp colour here is 75% its own hue and 25% white. The whole step fades out as `day` rises.

5. **Tug and people only:** at night add paint² × (0.42, 0.30, 0.24), so they keep their red and yellow.

**Special cases**

| Material | Rule |
|---|---|
| Walls | Two tide stains with a slightly wavy top edge. Below 1.35 m the paint is `#5c806b`. Below 2.35 m it is 14% darker. |
| Unlit glass | Always `#334d6b` before light |
| Lit pane | Between `#ffa845` and `#ffd680`, picked per window, × 1.1. Slightly uneven, like a curtain. About a third of the large panes show someone's silhouette. |
| Bulb | Bulb colour mixed 35% with `#fff2d6`, × 1.55 when on |
| Cloth | Sways: up to 0.26 m × distance below the line, at about 1.55 rad/s |
| Leaves | Same sway at 12% strength |

## 7. Lighting and fog

### The four times

Colours marked "add" and "ambient" are red, green, blue multipliers.

**Dry**

|  | Dawn 06:15 | Midday 12:30 | Dusk 19:15 | Night 23:30 |
|---|---|---|---|---|
| Sun or moon colour (add) | 0.418, 0.301, 0.117 | 0.4, 0.36, 0.1 | 0.569, 0.241, 0.052 | 0.03, 0.08, 0.1 |
| Ambient, facing up | 0.64, 0.66, 0.76 | 0.76, 0.84, 0.92 | 0.6, 0.49, 0.68 | 0.25, 0.38, 0.5 |
| Ambient, facing down | 0.56, 0.52, 0.64 | 0.64, 0.72, 0.84 | 0.47, 0.36, 0.55 | 0.17, 0.27, 0.4 |
| Sky, zenith | `#7fb2cc` | `#4fb6cc` | `#5c3a78` | `#0d1b3a` |
| Sky, horizon | `#ffcf9c` | `#e2f1f0` | `#ff7f5c` | `#1f4a64` |
| Fog colour | `#f4c8a4` | `#eaf4dc` | `#e0705c` | `#17385a` |
| Fog density per metre | 0.0048 | 0.0016 | 0.0026 | 0.0016 |
| Water, deep | `#1c5c68` | `#157f96` | `#2c1f56` | `#07142e` |
| Water, distant and shallow | `#b4c8c4` | `#7cd0d4` | `#a05070` | `#143a56` |
| Ward lamps `ward` | 0.36 | 0.025 | 0.36 | 0.9333 |
| City lights `city` | 1 | 0 | 1 | 1 |
| Adverts `adv` | 1 | 0.18 | 1 | 1 |
| `night` | 0.35 | 0 | 0.55 | 1 |
| `day` | 0.22 | 1 | 0.1 | 0 |

**In rain**

|  | Dawn 06:15 | Midday 12:30 | Dusk 19:15 | Night 23:30 |
|---|---|---|---|---|
| Sun or moon colour (add) | 0.058, 0.042, 0.016 | 0.056, 0.05, 0.014 | 0.08, 0.034, 0.007 | 0.004, 0.011, 0.014 |
| Ambient, facing up | 0.642, 0.672, 0.742 | 0.773, 0.84, 0.903 | 0.58, 0.535, 0.653 | 0.297, 0.379, 0.453 |
| Ambient, facing down | 0.56, 0.52, 0.64 | 0.64, 0.72, 0.84 | 0.47, 0.36, 0.55 | 0.17, 0.27, 0.4 |
| Sky, zenith | `#798a92` | `#66909c` | `#5b4459` | `#151f2e` |
| Sky, horizon | `#c4b19a` | `#b0c5ca` | `#b2695d` | `#1d374a` |
| Fog colour | `#c1ae9e` | `#b6c8c1` | `#a5625d` | `#1a2f46` |
| Fog density per metre | 0.0082 | 0.005 | 0.006 | 0.005 |
| Water, deep | `#184e58` | `#126c80` | `#251a49` | `#061127` |
| Water, distant and shallow | `#a7b6b4` | `#7ebec4` | `#8e526a` | `#173349` |
| Ward lamps `ward` | 0.516 | 0.265 | 0.468 | 0.9333 |
| City lights `city` | 1 | 0 | 1 | 1 |
| Adverts `adv` | 1 | 0.18 | 1 | 1 |
| `night` | 0.35 | 0 | 0.55 | 1 |
| `day` | 0.165 | 0.75 | 0.075 | 0 |

**Light direction**

|  | Dawn 06:15 | Midday 12:30 | Dusk 19:15 | Night 23:30 |
|---|---|---|---|---|
| Direction towards the light (x, y, z) | 0.956, 0.291, 0.023 | 0.355, 0.788, 0.503 | -0.958, 0.283, -0.043 | 0.432, 0.682, 0.591 |

### How the day moves

- **Colours** blend between the four sets with a smooth ease. They hold still from 09:30 to 16:00 (midday) and from 21:36 to 03:48 (night), and pass through dawn at 06:15 and dusk at 19:15.
- **Sun:** with s = π × (hour - 4.7) / 15.7, the direction is (0.95 cos s + 0.40 sin s, 0.05 + 0.86 sin s, -0.22 + 0.80 sin s), made unit length. It rises on the right and sets on the left.
- **Moon:** from 20:24 to 04:42 the light comes from (0.38, 0.60, 0.52). The `sun` curve fades to zero at both changeovers, so you never see the light jump.
- **Everything else** follows these curves:

| Curve | Hour → value, straight lines between |
|---|---|
| `ward` | 0→0.93, 2→0.62, 4.4→0.24, 6.25→0.36, 7.6→0.12, 9→0.025, 17.4→0.025, 18.4→0.08, 19.25→0.36, 20.2→0.7, 21→0.95, 24→0.93 |
| `city` | 0→1, 6.9→1, 7.25→0, 18.55→0, 18.65→1, 24→1 |
| `adv` | 0→1, 6.9→1, 7.4→0.18, 18.5→0.18, 18.65→1, 24→1 |
| `day` | 5.4→0, 6.25→0.22, 8.5→1, 16.5→1, 19.25→0.1, 20→0 |
| `night` | 4.8→1, 6.25→0.35, 7.5→0, 17.2→0, 19.25→0.55, 20.8→1 |
| `sun` | 0→1, 3.7→1, 4.7→0, 5.6→0.75, 7.5→1, 17.5→1, 19.4→0.85, 20.4→0, 21.4→1, 24→1 |

The city switches on in six minutes, all at once. The ward takes about three hours, one lamp at a time.

### Lamps coming on

Every lamp has a `comesOnAt` value from 0 to 1. A lamp starts to glow when `ward` reaches 0.92 × `comesOnAt`, and is full 0.07 later. By day a rain shower adds up to 0.24 to `ward`, so people put lights on.

### The light volume

The 198 ward lights aren't real-time lights. They are added into one small 3D texture, redone only when a lamp changes.

- **Box:** corner (-17, -1, -44), size 34 × 25 × 52 m, 48 × 32 × 52 cells.
- **Each light adds** colour × power × 1.05 × (1 - d²/57.8)² / (1 + 0.62 d²), and stops at 7.6 m.
- **A second texture** holds the average direction to the light.
- Read it 0.5 m out from the surface, along its normal.

### Shadows

One directional shadow map, 2048 px, covering 60 × 60 m around (0, 4, -8). Edges are nearly hard. The city doesn't cast or receive ward shadows.

### Fog

- Amount = 1 - exp(-density × (distance - 26 m)). Nothing within 26 m is fogged.
- The amount is rounded to sixths, so fog arrives in flat layers.
- Ward objects more than 40 m away get at least 0.22. That sets tower C back.
- City buildings get at least 0.14, or 0.28 below y = 38. Multiply that by 0.45 at midday. Adverts and light strips get only 42% of the fog and no minimum, so the city still glows in rain.
- When the city is lit, its glow is added to the fog colour near the horizon.

### Sky

- Two-colour sky from horizon to zenith, half smooth and half in flat bands.
- Flat clouds with a thin pen edge. Rain brings more of them.
- At night, a banded glow over the city and four beams that swing together.
- Fireworks: six bursts of 120 sparks, two starting every 1.6 s, 112 to 164 m up behind the city. Bright at night, fainter at dusk, barely there at dawn.

## 8. Rain

One value, 0 to 1, eased over about 1.1 seconds. Besides the table above:

- **Streaks:** two layers of thin, slanted, pale lines drawn over the picture, up to 50% strong. They pick up the glow behind them.
- **Rings on the water:** about 0.67 m apart, fixed to the world, fading out by 44 m.
- **Sun** drops to 14%.
- Clouds spread, and the city's glow in the sky grows by up to 55%.

## 9. Water

The surface is flat. All the movement is in the picture on it. From the bottom layer up:

1. **What lies beneath:** the drowned scene, bent slightly by the waves. It darkens in 4 m steps towards the deep colour, so lower floors fade in flat bands. Lit drowned windows are never darkened away.
2. **Distance:** mixes towards the shallow colour in two hard steps, 35% beyond 34 m and 30% more beyond 70 m.
3. **Reflection:** a mirrored view of the scene at half resolution, cut into horizontal slices that slide sideways. By day it is faint (14%). At night only bright things reflect (above 0.55), at 80%.
4. **City light:** its reflection stops in a hard edge at about z = -48, well short of the ward. In dusk light the edge is softer.
5. **Pale glints:** short strokes, 85% by day and 35% at night.
6. **Pen ripples:** thin dark lines. After dark they turn gold wherever lamplight touches the water.
7. **Waterline:** a pale line on anything within 0.16 m below the surface.

**The tug's movement,** with t in seconds:

- Height: 0.02 + 0.09 sin(0.83t) + 0.04 sin(1.37t + 1)
- Roll: 0.035 sin(0.71t + 0.6) + 0.012 sin(1.9t)
- Pitch: 0.022 sin(0.57t)
- Turn: -0.5 + 0.025 sin(0.19t)

## 10. Neon

- **Tubes** are bent by hand. Each point is moved up to 17% of one grid square and each letter tilted up to ±0.045 rad. Salvaged city letters are perfectly straight.
- **Letters** are drawn on a 4 × 6 grid as strokes. The shapes are in `GLY` in `source/scene.js`.
- **Lit tube:** the edge is colour² × 1.15 and the core is the colour mixed 35% with near-white, all × 1.65. Keep the edge saturated. A white tube reads as city.
- **Unlit tube:** the colour mixed 35% with white, lit like the day around it. At midday the signs read as painted glass.
- **State:** `steady`, `failing` (drops to 12% now and then) or `dead`.
- Put a dark board behind any sign that has to be read.

| Sign | Colour | Where (x, y, z) | Why it is there |
|---|---|---|---|
| TEA and a cup | red, cream | -7.0, 11, -4.7 | The tea room upstairs. The A is failing. |
| FIX and an arrow | amber, red | 5.6, 12, -4.4 | Repairs, one level down |
| Bowl and steam | pink, cream | 6.5, 6.7, -2.4 | Soup |
| FUEL and an arrow | jade, amber | -3.8, 3.1, -0.9 | Where boats come alongside. The U is failing. |
| LINE | salvaged white | 2.0 to 5.3, 7.4, -2.0 | Four letters off a city perfume sign, now marking the washing line. The E never worked. |
| Cross | jade | -5.4, 6.6, -8.4 | The nurse |
| Big O | salvaged white | 8.1, 18.6, -6.9 | From the same sign. The ward's lighthouse. A quarter of it is dead. |
| ROOMS | pink | -6.3, 12.7 to 24.3, -38.8 | Beds to let. One O is dead and the S is failing. |
| 8 over a wave | amber | -9.4, 3, -38.3 | Eight storeys of water under you |
| MAVIS | red | on the wheelhouse | The tug's name |
| BREAD, TEA, KEYS, SOUP, RICE, TOOLS, FISH, ICE | mixed | over the shops | What each shop sells |

Strings of small coloured bulbs cross the gap and run along both galleries. The tug carries a jade light and a red light by the bow, and a lamp on the wheelhouse roof.

## 11. Outlines

The line is found in screen space from three buffers: depth, surface normal and object ID. Neighbouring samples are taken 0.72 of a CSS pixel away, which draws a line of about 1.5 CSS pixels.

| Line | Found by | Strength | Drawn out to |
|---|---|---|---|
| Silhouette | A bend in 1/depth above 1.2 to 3.5% | 100% | any distance |
| Object against object | Different IDs | 72% | 55 m |
| Crease | Normals differ, 1 - dot above 0.10 to 0.45 | 55% | 34 m |
| City silhouette | As above | 70% | any distance |
| City crease | As above | 30% | any distance |

Ward lines fade to 55% between 45 and 75 m. Lines around neon and bulbs are cut to 25%.

**Which ink**

1. Start with navy. By day, mix in the surface's own colour.
2. After dark, a line may turn copper or gold only if **all** of these are true:
   - none of the five pixels tested (centre, left, right, up, down) belongs to a **thin** part
   - depth jumps by more than 0.85% there, so it is a real outer edge
   - the paint isn't nearly black, so tyres stay dark
3. Lamp brightness above 0.22 gives copper, above 0.38 gives gold. On pale walls, use copper instead of gold.

**Thin parts** are marked `"thin": true` in `layout.json`: rails, posts, struts, ladders, cables and small window bars. The test is simple. A box is thin if its middle dimension is under 0.2 m. A tube is thin if its radius is under 0.11 m. Nothing on the tug is thin.

**After dark**, a thin part keeps its ink on itself at 72%, and only 10% spills onto what is behind it. This is what stops railings looking too heavy. Inner lines of solid shapes drop to 80%.

## 12. The city

**Placement**

- **Sea wall:** sheer and white, its face at z = -125, its top at y = 9. Two light strips run along it, at y = 1.2 and 9.2.
- **Open water:** about 73 m from the back of tower C to the wall, and 124 m from the tug.
- **Promenade:** just behind the wall. A clipped tree and a lamp globe every 7 m, six domes, and 560 people.
- **Viaduct:** deck at y = 31.4, z = -141. Three trams, each 36 m long, run at 12 to 14 m/s.
- **Big wheel:** centre (21, 29, -138), radius 17 m, turning at 0.055 rad/s.
- **Towers:** 43 in total, 60 to 186 m tall, in five shapes: stepped with roof gardens, round, paired with sky bridges, bulb-topped, and twisted. Thirteen are placed by hand for the view; the rest fill the sides.
- **Airship:** a slow drift around (2, 84, -152), with a 17 × 5.4 m screen.

**Behaviour**

- **Day:** pale and gleaming, with faint glass bands and one soft highlight per face. Adverts are washed out, at 18% of their night strength.
- **Night:** one slow wave of colour climbs every building at once, from cyan `#4db8ff` to violet `#9e80ff` with pink `#ff85db` passing through. Windows are cool white, cyan, violet and pink. Never amber.
- **Adverts** change every 6 seconds, all together, with a wipe upwards.
- **The crowd** strolls and bounces. Some barely move.

**Invented brands:** Osseline (perfume), Vessaly (sky homes), Nuvemi (sky baths), Zephra (dancing), Orvello (cocktails), Plinthe (jewels), Halloway Roof (fruit), and a "Tonight and every night" card. Artwork is drawn in `source/ads.js`. I haven't checked the names against real trademarks, so do that before release.

## 13. Building it in Godot

I haven't built any of this in Godot. The engine facts below were checked against its documentation; the approach is my recommendation.

**Order of work**

1. **Import the layout.** Write an editor script that reads `layout.json` and makes boxes, cylinders, ellipsoids and cables. Merge them by part. Store each object's ID and thin flag in vertex data.
2. **Flat materials and the clock.** One unshaded shader for the ward. Put the section 7 values in global shader uniforms, driven by one time-of-day script.
3. **Light volume.** Fill an `ImageTexture3D`. Its `update()` can replace the data at runtime, as long as size and format stay the same.
4. **Outlines.**
5. **Water and reflection.**
6. **City, neon, rain, then glow.**

**Settle these early**

- **Use the Forward+ renderer.** It gives shaders Godot's own normal texture, which Mobile and Compatibility don't.
- **Outlines also need an object ID and a thin flag, which Godot doesn't provide.** Render the scene a second time into a `SubViewport` with a material that writes the ID and thin flag, then draw the lines in a full-screen pass using those, depth and the normal texture. The Compositor is an alternative place to run that pass, but its effects are still marked experimental.
- **There is no built-in flat-mirror reflection.** Use a second camera mirrored below the water, in a half-size `SubViewport`. In the ward shader, discard anything below y = 0 when the camera is under the water. Community add-ons exist if you'd rather not write it.
- **Speed:** outlines and reflection each draw the scene again, so build and time those two first, on the slowest computer you plan to support. If you have room to spare, raise the reflection to full size. If not, leave the smallest props out of it.

**Glow and finish:** blur only what is brighter than 1.0, at quarter size, and add 42% of it back. Then soften highlights above 0.9 and apply FXAA.

## 14. Known gaps in the reference

Fix these in the rebuild; don't copy them.

- **The towers have blank sides.** Towers A and B have only their gap face and front face. Tower C has only its front. See `views/above-front-midday.jpg`. The game needs the other sides.
- **Water lines stretch from above.** The ripples, glints and reflection slices are spaced by distance from the camera. That looks right at walking and boat height, but they smear when you look steeply down, as in `views/above-plan-midday.jpg`. Fix them to the world instead.
- **Rain streaks are flat on the screen.** They don't change with depth or when the camera looks up.
- **The camera's own walkway doesn't exist.** There is only a short rail at z = 19.7.
- **No insides and no collision.** Doors and shops are fronts only.
- **The lamplight ignores walls.** A light can reach the far side of a thin wall.
- **Speed hasn't been measured on a real graphics card.** The browser version lowers its own sharpness if it falls below about 30 frames a second. The game doesn't need that.
