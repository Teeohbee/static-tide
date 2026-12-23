class_name WardPeriod
extends RefCounted
# The city of 1974, in pieces to put anywhere: fat rounded letters, stripes, awnings, tins, tellies, a payphone, a
# jukebox. Each is built round the point given, facing +z.

const Role := WardPalette.Role
const EXACT := {"exact": true}
const STRIPES := ["cloth4", "sheet2", "cloth2"]  # Mustard, burnt orange, oxblood

# Letters like blown-up balloons, over a darker shadow of themselves. `at` is the middle of the word's foot
static func lettering(b: WardKit, text: String, at: Vector3, height: float, paint: String, shadow: String, role := Role.LAMP, comes_on := 0.3) -> void:
	var k := height / 6.0
	var fat := height * 0.115
	var step := height * 0.94
	var from := at.x - width_of(text, height) / 2.0
	for i in text.length():
		var narrow := text[i] == "'" or text[i] == "I"
		var corner := Vector3(from + fat - (k if narrow else 0.0), at.y + fat, at.z)
		for layer: Array in [[shadow, Role.WOOD, fat * 1.5, Vector3(0.012, -0.018, -fat * 0.9)], [paint, role, fat, Vector3.ZERO]]:
			for stroke: Array in WardGlyphs.STROKES.get(text[i], []):
				_fat_stroke(b, stroke, corner + (layer[3] as Vector3), k * 0.84, layer[2], layer[0], layer[1], comes_on)
		if role == Role.LAMP:
			b.glow(corner + Vector3(2.0 * k, 3.0 * k, 0.4), paint, 0.12 + height * 0.3, comes_on)
		from += step * (0.56 if narrow else 1.0)

static func width_of(text: String, height: float) -> float:
	var width := 0.0
	for letter in text:
		width += height * 0.94 * (0.56 if letter == "'" or letter == "I" else 1.0)
	return width

static func _fat_stroke(b: WardKit, stroke: Array, corner: Vector3, k: float, radius: float, paint: String, role: int, comes_on: float) -> void:
	var last := Vector3.INF
	for j in range(0, stroke.size(), 2):
		var p := corner + Vector3(float(stroke[j]) * k, float(stroke[j + 1]) * k, 0)
		if last != Vector3.INF:
			b.tube(last, p, radius, radius, paint, role, {"sides": 8, "open": true, "exact": true, "random": comes_on})
		b.ball(p, Vector3.ONE * radius, paint, role, {"sides": 8, "random": comes_on})
		last = p

# Three bands, one above another, across a face
static func stripes(b: WardKit, at: Vector3, width: float, band: float, paints := STRIPES) -> void:
	for i in paints.size():
		b.box(at - Vector3(0, i * band, 0), Vector3(width, band * 0.92, 0.024), paints[i], Role.WOOD, EXACT)

# A striped awning with a scalloped hem. `at` is the middle of its back edge
static func awning(b: WardKit, at: Vector3, width: float, reach: float, drop: float, strips := 8) -> void:
	var each := width / strips
	var slope := atan2(drop, reach)
	var length := Vector2(reach, drop).length()
	var rail := Vector3(0, at.y - drop - 0.02, at.z + reach - 0.04)
	b.tube(rail + Vector3(at.x - width / 2.0, 0, 0), rail + Vector3(at.x + width / 2.0, 0, 0), 0.025, 0.025, "funnel", Role.METAL)
	for i in strips:
		var x := at.x + (i - (strips - 1) / 2.0) * each
		var paint := "cloth1" if i % 2 else "tarp2"
		b.box(Vector3(x, at.y - drop / 2.0, at.z + reach / 2.0), Vector3(each * 0.99, 0.05, length), paint, Role.CLOTH, {"turn_x": slope, "exact": true})
		var hem := Vector3(x, at.y - drop - 0.03, at.z + reach - 0.02)
		b.tube(hem, hem + Vector3(0, 0, 0.035), each * 0.48, each * 0.48, paint, Role.CLOTH, {"sides": 10, "exact": true})

static func tin(b: WardKit, at: Vector3, radius: float, height: float, paint: String, label := "cloth1") -> void:
	b.pillar(at, radius, radius, height, paint, Role.TANK, {"sides": 10, "exact": true})
	b.pillar(at + Vector3(0, height * 0.28, 0), radius * 1.03, radius * 1.03, height * 0.4, label, Role.TANK, {"sides": 10, "exact": true})
	b.pillar(at + Vector3(0, height, 0), radius * 0.92, radius * 0.92, 0.008, "steel", Role.METAL, {"sides": 10, "exact": true})

static func tin_stack(b: WardKit, at: Vector3, rows: int, paints: Array) -> void:
	const RADIUS := 0.075
	const HEIGHT := 0.15
	for row in rows:
		for i in rows - row:
			tin(b, at + Vector3((i - (rows - row - 1) / 2.0) * RADIUS * 2.08, row * (HEIGHT + 0.008), 0), RADIUS, HEIGHT, paints[(i + row) % paints.size()])

static func bowls(b: WardKit, at: Vector3, count: int) -> void:
	for i in count:
		b.pillar(at + Vector3(0, i * 0.045, 0), 0.07, 0.13, 0.065, "cloth1" if i % 2 else "sheet2", Role.TANK, {"sides": 10, "exact": true})

# A tub of bait with a rounded lid
static func tub(b: WardKit, at: Vector3, radius: float, paint: String) -> void:
	b.pillar(at, radius * 0.86, radius, radius * 1.3, paint, Role.TANK, {"sides": 10, "exact": true})
	b.pillar(at + Vector3(0, radius * 1.3, 0), radius * 1.08, radius * 1.02, radius * 0.22, "frame", Role.TANK, {"sides": 10, "exact": true})

# A smoked glass globe on a rod from `top`
static func globe(b: WardKit, at: Vector3, size: float, top: float, paint := "lamp", power := 1.0) -> void:
	b.tube(at + Vector3(0, size * 0.9, 0), Vector3(at.x, top, at.z), 0.012, 0.012, "funnel", Role.METAL)
	b.pillar(at + Vector3(0, size * 0.82, 0), size * 0.5, size * 0.3, size * 0.3, "funnel", Role.METAL, {"sides": 10, "exact": true})
	b.ball(at, Vector3.ONE * size, paint, Role.LAMP, {"sides": 12, "random": 0.05})
	b.glow(at, paint, power * 1.5, 0.05)

# A portable telly in a rounded plastic case
static func telly(b: WardKit, at: Vector3, size: float, paint := "sheet2", screen := "njade") -> void:
	var deep := size * 0.8
	var middle := at + Vector3(0, size * 0.46, 0)
	b.box(middle, Vector3(size, size * 0.62, deep), paint, Role.TANK, EXACT)
	b.box(middle, Vector3(size * 0.8, size * 0.84, deep), paint, Role.TANK, EXACT)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := middle + Vector3(x * size * 0.4, y * size * 0.31, 0)
			b.tube(corner - Vector3(0, 0, deep / 2.0), corner + Vector3(0, 0, deep / 2.0), size * 0.11, size * 0.11, paint, Role.TANK, {"sides": 10, "exact": true})
	b.box(middle + Vector3(-size * 0.08, 0, deep * 0.5), Vector3(size * 0.62, size * 0.52, 0.02), "nboard", Role.TANK, EXACT)
	b.box(middle + Vector3(-size * 0.08, 0, deep * 0.52), Vector3(size * 0.52, size * 0.42, 0.02), screen, Role.LAMP, {"exact": true, "random": 0.1})
	b.glow(middle + Vector3(0, 0, deep), screen, size * 0.5, 0.1)
	for i in 2:
		var knob := middle + Vector3(size * 0.36, size * (0.14 - i * 0.2), deep * 0.5)
		b.tube(knob, knob + Vector3(0, 0, 0.025), size * 0.055, size * 0.055, "frame", Role.TANK, {"sides": 8, "exact": true})
	for side: float in [-1.0, 1.0]:
		b.tube(middle + Vector3(0, size * 0.41, 0), middle + Vector3(side * size * 0.34, size * 0.95, 0), 0.007, 0.005, "steel", Role.METAL)

# A wall payphone under a half-round hood, its back on z = 0
static func payphone(b: WardKit, at: Vector3) -> void:
	b.box(at + Vector3(0, 0, 0.03), Vector3(0.62, 0.95, 0.06), "sheet2", Role.TANK, EXACT)
	b.tube(at + Vector3(-0.31, 0.47, 0.03), at + Vector3(0.31, 0.47, 0.03), 0.17, 0.17, "sheet2", Role.TANK, {"sides": 14, "exact": true})
	b.box(at + Vector3(0, 0.02, 0.12), Vector3(0.34, 0.5, 0.14), "frame", Role.TANK, EXACT)
	b.box(at + Vector3(0, 0.17, 0.195), Vector3(0.22, 0.1, 0.02), "njade", Role.LAMP, {"exact": true, "random": 0.1})
	for i in 9:
		b.box(at + Vector3((i % 3 - 1) * 0.07, 0.05 - floorf(i / 3.0) * 0.07, 0.195), Vector3(0.045, 0.045, 0.02), "wood2", Role.TANK, EXACT)
	b.tube(at + Vector3(-0.24, 0.2, 0.13), at + Vector3(-0.24, -0.08, 0.13), 0.028, 0.028, "nboard", Role.TANK, {"sides": 8, "exact": true})
	for y: float in [0.2, -0.08]:
		b.ball(at + Vector3(-0.24, y, 0.15), Vector3(0.045, 0.035, 0.05), "nboard", Role.TANK, {"sides": 8})
	b.tube(at + Vector3(-0.24, -0.1, 0.12), at + Vector3(-0.08, -0.36, 0.1), 0.01, 0.01, "nboard", Role.TANK)

# A jukebox, `wide` across: an arched top with a lit arch, a lit window of cards and a grille
static func jukebox(b: WardKit, at: Vector3, wide := 0.86, deep := 0.42) -> void:
	var r := wide / 2.0
	var shoulder := 1.02
	b.box(at + Vector3(0, shoulder / 2.0, deep / 2.0), Vector3(wide, shoulder, deep), "wood2", Role.WOOD, EXACT)
	b.tube(at + Vector3(0, shoulder, 0), at + Vector3(0, shoulder, deep), r, r, "wood2", Role.WOOD, {"sides": 20, "exact": true})
	for ring: Array in [[r * 0.86, "namber", Role.LAMP, 0.012], [r * 0.68, "cloth2", Role.TANK, 0.02], [r * 0.56, "npink", Role.LAMP, 0.026], [r * 0.46, "nboard", Role.TANK, 0.032]]:
		var face := Vector3(0, shoulder, deep)
		b.tube(at + face, at + face + Vector3(0, 0, ring[3]), ring[0], ring[0], ring[1], ring[2], {"sides": 20, "exact": true, "random": 0.1})
	for side: float in [-1.0, 1.0]:
		b.box(at + Vector3(side * r * 0.8, shoulder * 0.52, deep + 0.012), Vector3(r * 0.14, shoulder * 0.86, 0.024), "namber", Role.LAMP, {"exact": true, "random": 0.1})
	b.box(at + Vector3(0, shoulder * 0.8, deep + 0.025), Vector3(r * 1.24, 0.2, 0.05), "ncream", Role.LAMP, {"exact": true, "random": 0.1})
	for i in 5:
		b.box(at + Vector3((i - 2) * r * 0.24, shoulder * 0.8, deep + 0.055), Vector3(r * 0.03, 0.18, 0.01), "wood2", Role.WOOD, EXACT)
	b.box(at + Vector3(0, 0.38, deep + 0.012), Vector3(r * 1.24, 0.5, 0.024), "nboard", Role.TANK, EXACT)
	for i in 6:
		b.box(at + Vector3((i - 2.5) * r * 0.2, 0.38, deep + 0.03), Vector3(0.02, 0.48, 0.02), "funnel", Role.METAL, EXACT)
	b.glow(at + Vector3(0, shoulder, deep + 0.4), "namber", 0.7, 0.1)
	b.glow(at + Vector3(0, shoulder + 0.2, deep + 0.3), "npink", 0.25, 0.1)

# A sunburst clock on a wall, its back on z = 0
static func clock(b: WardKit, at: Vector3, size: float) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(cos(a), sin(a), 0)
		b.tube(at + out * size * 0.4 + Vector3(0, 0, 0.03), at + out * size * (1.0 if i % 2 else 0.78) + Vector3(0, 0, 0.03), 0.02, 0.008, "funnel" if i % 2 else "wood2", Role.WOOD)
	b.tube(at, at + Vector3(0, 0, 0.06), size * 0.46, size * 0.46, "wood2", Role.WOOD, {"sides": 16, "exact": true})
	b.tube(at + Vector3(0, 0, 0.06), at + Vector3(0, 0, 0.07), size * 0.38, size * 0.38, "frame", Role.TANK, {"sides": 16, "exact": true})
	b.box(at + Vector3(0, size * 0.12, 0.08), Vector3(0.015, size * 0.26, 0.01), "nboard", Role.TANK, EXACT)
	b.box(at + Vector3(size * 0.08, 0, 0.08), Vector3(size * 0.18, 0.015, 0.01), "nboard", Role.TANK, EXACT)
