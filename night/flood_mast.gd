class_name FloodMast
extends RefCounted
# The town hall's clock tower, up to its clocks in water, and the flood warning mast on its roof: sirens, and three lamps with only all clear still lit

const Role := WardPalette.Role
const EXACT := {"exact": true}
const WIDE := 4.4  # What the tug meets
const HALF := WIDE / 2.0
const ROOF := 4.2
const TOP := 13.5
const BRICK := "7d3b31"  # The lamp is cyan, and turns anything paler green
const PALE := "8c6460"
const HALL := -2.4  # The rest of the building, under her keel
const BAND := 1.4
const LOWEST := 2  # The first number on the gauge that's drawn, well under water
const STOPPED_AT := [0.9, 3.9]  # Radians past twelve: the hour hand, then the minute hand
const DEAD_LAMPS := {-1.0: "4a3014", -3.3: "431812"}

static func draw(kit: WardKit) -> void:
	_tower(kit)
	for side in 4:
		kit.push(0, 0, 0, side * PI / 2.0)
		_clock(kit, Vector3(-0.95, 2.75, HALF - 0.1))
		_gauge(kit, Vector3(1.05, 0, HALF - 0.1))
		kit.pop()
	_sirens(kit, 8.5)
	for x: float in DEAD_LAMPS:
		kit.push(x, TOP - 0.2, 0)
		signal_lamp(kit, DEAD_LAMPS[x], Role.TANK)
		kit.pop()
	kit.tube(Vector3(0, 11.6, 0), Vector3(-2.2, TOP - 0.2, 0), 0.07, 0.07, "steel")
	_power(kit)

static func _tower(kit: WardKit) -> void:
	kit.box(Vector3(0, HALL / 2.0 - 7.0, -2.6), Vector3(13.0, 14.0 + HALL, 4.6), "wallA", Role.WALL, EXACT)
	kit.box(Vector3(0, HALL, -2.6), Vector3(13.6, 0.3, 5.2), "slab", Role.WALL, EXACT)
	kit.box(Vector3(0, ROOF / 2.0 - 7.0, 0), Vector3(HALF * 2.0 - 0.3, ROOF + 14.0, HALF * 2.0 - 0.3), BRICK, Role.TANK, EXACT)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(x * (HALF - 0.2), ROOF / 2.0 - 2.0, z * (HALF - 0.2)), Vector3(0.4, ROOF + 4.0, 0.4), "5f2c26", Role.TANK, EXACT)
	kit.box(Vector3.ZERO, Vector3(HALF * 2.0 - 0.1, 1.5, HALF * 2.0 - 0.1), "33241f", Role.TANK, EXACT)
	kit.box(Vector3(0, ROOF, 0), Vector3(HALF * 2.0 + 0.5, 0.4, HALF * 2.0 + 0.5), PALE, Role.TANK, EXACT)
	kit.box(Vector3(0, ROOF + 0.3, 0), Vector3(HALF * 2.0, 0.3, HALF * 2.0), "5f2c26", Role.TANK, EXACT)
	kit.box(Vector3(0, ROOF + 0.65, 0), Vector3(1.5, 0.5, 1.5), BRICK, Role.TANK, EXACT)
	for i in 3:
		kit.pillar(Vector3(0, ROOF + 0.9 + i * 0.8, 0), 0.3, 0.3, 0.8, ["cloth2", PALE, "cloth2"][i], Role.TANK, {"sides": 10, "exact": true})

static func _clock(kit: WardKit, at: Vector3) -> void:
	kit.tube(at, at + Vector3(0, 0, 0.12), 0.88, 0.88, "wood2", Role.TANK, {"sides": 20, "exact": true})
	kit.tube(at + Vector3(0, 0, 0.12), at + Vector3(0, 0, 0.15), 0.74, 0.74, PALE, Role.TANK, {"sides": 20, "exact": true})
	for i in 4:
		var out := Vector3(sin(i * PI / 2.0), cos(i * PI / 2.0), 0)
		kit.box(at + out * 0.6 + Vector3(0, 0, 0.17), Vector3(0.1, 0.1, 0.04) + out.abs() * 0.1, "nboard", Role.TANK, EXACT)
	for i in 2:
		var long: float = [0.36, 0.56][i]
		var turn: float = STOPPED_AT[i]
		kit.box(at + Vector3(sin(turn), cos(turn), 0) * long * 0.45 + Vector3(0, 0, 0.19), Vector3(0.11, long, 0.04), "nboard", Role.TANK, {"exact": true, "turn_z": -turn})

# Painted to be read from the river, and the water stands well up it
static func _gauge(kit: WardKit, at: Vector3) -> void:
	const ACROSS := 1.35
	const DIGIT := Vector2(0.55, 0.92)
	for i in 5:
		var middle := at + Vector3(0, (i - 1.5) * BAND, 0.06)
		var is_red := i % 2 == 0
		kit.box(middle, Vector3(ACROSS, BAND, 0.14), "5c1f19" if is_red else PALE, Role.TANK, EXACT)
		var ink := PALE if is_red else "nboard"
		painted(kit, str(LOWEST + i), middle + Vector3(-0.42, -DIGIT.y / 2.0, 0.08), DIGIT, 0.0, 0.17, ink)
		for tick in 4:
			var long := 0.38 if tick == 0 else 0.24
			kit.box(middle + Vector3(ACROSS / 2.0 - long / 2.0, (tick / 4.0 - 0.375) * BAND, 0.08), Vector3(long, 0.09, 0.02), ink, Role.TANK, EXACT)

# Letters laid on flat, as with a wide brush. `at` is the foot of the first
static func painted(kit: WardKit, text: String, at: Vector3, letter: Vector2, gap: float, thick: float, paint: String) -> void:
	for i in text.length():
		for stroke: Array in WardGlyphs.STROKES[text[i]]:
			var line := PackedVector2Array()
			for j in range(0, stroke.size(), 2):
				line.append(Vector2(at.x + i * (letter.x + gap) + float(stroke[j]) * letter.x / 4.0, at.y + float(stroke[j + 1]) * letter.y / 6.0))
			WardPeriod.ribbon(kit, line, thick, paint, at.z, 0.0, Role.TANK)

static func _sirens(kit: WardKit, y: float) -> void:
	kit.pillar(Vector3(0, y - 0.45, 0), 0.42, 0.42, 0.9, "cloth2", Role.TANK, {"sides": 10, "exact": true})
	for side in 4:
		kit.push(0, y, 0, side * PI / 2.0 + PI / 4.0, 0.1)
		kit.tube(Vector3(0, 0, 0.3), Vector3(0, 0, 0.75), 0.2, 0.26, "8f5a2c", Role.TANK, {"sides": 12, "exact": true})
		kit.tube(Vector3(0, 0, 0.75), Vector3(0, 0, 1.6), 0.26, 0.82, "8f5a2c", Role.TANK, {"sides": 12, "exact": true, "open": true, "joined": true})
		kit.tube(Vector3(0, 0, 1.56), Vector3(0, 0, 1.68), 0.86, 0.86, PALE, Role.TANK, {"sides": 12, "exact": true})
		kit.tube(Vector3(0, 0, 1.68), Vector3(0, 0, 1.7), 0.7, 0.7, "nboard", Role.TANK, {"sides": 12, "exact": true})
		kit.ball(Vector3(0, 0, 1.68), Vector3(0.24, 0.24, 0.2), "cloth2", Role.TANK, {"sides": 8})
		kit.pop()

# A caged globe hung from a hook, its foot 3.1 m below
static func signal_lamp(kit: WardKit, paint: String, role: int) -> void:
	kit.pillar(Vector3(0, -0.8, 0), 0.05, 0.05, 0.8, "steel")
	kit.pillar(Vector3(0, -0.85, 0), 0.6, 0.45, 0.15, "steel", Role.METAL, {"sides": 10})
	kit.ball(Vector3(0, -1.9, 0), Vector3(0.85, 1.05, 0.85), paint, role, {"sides": 12, "random": 0.05})
	for rib in 6:
		var out := Vector3(cos(rib * TAU / 6.0), 0, sin(rib * TAU / 6.0))
		for i in 6:
			var from := i * PI / 6.0
			var to := (i + 1) * PI / 6.0
			kit.tube(Vector3(0, -1.9 + cos(from) * 1.12, 0) + out * sin(from) * 0.92, Vector3(0, -1.9 + cos(to) * 1.12, 0) + out * sin(to) * 0.92, 0.04, 0.04, "steel", Role.METAL, {"sides": 4, "exact": true})
	kit.pillar(Vector3(0, -3.12, 0), 0.3, 0.4, 0.16, "steel", Role.METAL, {"sides": 10})

# Sun on the roof keeps it going with nobody there
static func _power(kit: WardKit) -> void:
	for side: float in [-1.0, 1.0]:
		sun_panel(kit, Vector3(side * 1.45, ROOF + 0.45, 0.0), Vector2(1.3, 2.0), side * PI / 2.0)
	kit.tube(Vector3(0.36, ROOF + 0.5, 0.36), Vector3(0.2, 8.1, 0.2), 0.045, 0.045, "nboard", Role.TANK)

# A solar panel in a pale frame, propped up to face +z before it's turned
static func sun_panel(kit: WardKit, at: Vector3, size: Vector2, turn: float) -> void:
	const TILT := 0.62
	kit.push(at.x, at.y, at.z, turn)
	for x: float in [-0.4, 0.4]:
		kit.box(Vector3(x * size.x, size.y * 0.28, -size.y * 0.3), Vector3(0.09, size.y * 0.56, 0.09), "steel", Role.METAL, EXACT)
	kit.push(0, size.y * 0.32, 0, 0, TILT)
	kit.box(Vector3.ZERO, Vector3(size.x + 0.16, 0.08, size.y + 0.16), "5a4644", Role.TANK, EXACT)
	kit.box(Vector3(0, 0.06, 0), Vector3(size.x, 0.06, size.y), "2c4260", Role.TANK, EXACT)
	for i in 2:
		kit.box(Vector3((i - 0.5) * size.x / 1.5, 0.1, 0), Vector3(0.04, 0.02, size.y), PALE, Role.TANK, EXACT)
	for i in 3:
		kit.box(Vector3(0, 0.1, (i - 1) * size.y / 4.0), Vector3(size.x, 0.02, 0.04), PALE, Role.TANK, EXACT)
	kit.pop()
	kit.pop()
