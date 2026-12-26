class_name HomeProps
extends RefCounted
# Small things people leave about at Home. Each is built round the point given, standing on it, facing +z.

const Role := WardPalette.Role
const EXACT := {"exact": true}

# A flat uneven patch on a floor, a hair above `at`
static func blot(b: WardKit, at: Vector3, across: Vector2, paint: String, seed_value: int, role := Role.SHEET, uneven := 0.22, joined := false) -> void:
	const AROUND := 18
	var r := WardRng.new(seed_value)
	b.start(paint, role, {"random": 0.5, "joined": joined})
	var middle := b.vertex(at, Vector3.UP, 0, 0)
	var last := -1
	var first := -1
	for i in AROUND:
		var a := TAU * i / AROUND
		var out := 1.0 - r.next() * uneven
		var p := Vector3(cos(a) * across.x * out, 0, sin(a) * across.y * out)
		var rim := b.vertex(at + p, Vector3.UP, p.x, p.z)
		if last >= 0:
			b.triangle(middle, last, rim)
		else:
			first = rim
		last = rim
	b.triangle(middle, last, first)

# Rain standing on a floor: a wet stain with the sky in it
static func puddle(b: WardKit, at: Vector3, across: Vector2, seed_value: int) -> void:
	blot(b, at, across, "a08c6c", seed_value, Role.SHEET, 0.35)
	blot(b, at + Vector3(across.x * 0.05, 0.006, 0), across * 0.84, "8d8a7c", seed_value + 1, Role.SHEET, 0.35, true)
	blot(b, at + Vector3(across.x * 0.2, 0.012, -across.y * 0.15), across * Vector2(0.5, 0.3), "b8a690", seed_value + 2, Role.SHEET, 0.4, true)

# A band of floor paint along a line of points (x, z), its corners mitred
static func floor_band(b: WardKit, y: float, line: PackedVector2Array, width: float, paint: String, aside := 0.0) -> void:
	b.push(0, y, 0, 0, PI / 2.0)
	WardPeriod.ribbon(b, line, width, paint, 0.0, aside, Role.SHEET)
	b.pop()

static func ring(b: WardKit, at: Vector3, radius: float, thick: float, paint: String, upright := false, role := Role.TANK, sides := 12) -> void:
	b.start(paint, role)
	var last := Vector3.INF
	for i in sides + 1:
		var a := TAU * i / sides
		var p := at + (Vector3(cos(a), sin(a), 0) if upright else Vector3(cos(a), 0, sin(a))) * radius
		if last != Vector3.INF:
			b.tube(last, p, thick, thick, paint, role, {"sides": 6, "keep": true, "open": true, "exact": true})
		last = p

static func rope_coil(b: WardKit, at: Vector3, radius: float, turns := 3) -> void:
	for i in turns:
		ring(b, at + Vector3(0.02 * (i % 2), 0.045 + i * 0.07, 0), radius - 0.02 * i, 0.042, "rope", false, Role.WOOD, 10)

static func crate(b: WardKit, at: Vector3, size: Vector3, paint: String, turn := 0.0) -> void:
	b.push(at.x, at.y, at.z, turn)
	b.box(Vector3(0, size.y / 2.0, 0), size - Vector3.ONE * 0.05, "wood2", Role.WOOD, EXACT)
	for i in 3:
		b.box(Vector3(0, size.y * (0.18 + i * 0.32), 0), Vector3(size.x, size.y * 0.24, size.z), paint, Role.WOOD, EXACT)
	b.pop()

static func barrel(b: WardKit, at: Vector3, radius: float, high: float, paint: String, water := false) -> void:
	b.pillar(at, radius * 0.88, radius, high * 0.5, paint, Role.TANK, {"sides": 12, "exact": true})
	b.pillar(at + Vector3(0, high * 0.5, 0), radius, radius * 0.88, high * 0.5, paint, Role.TANK, {"sides": 12, "exact": true, "joined": true})
	for y: float in [0.22, 0.72]:
		b.pillar(at + Vector3(0, high * y, 0), radius * 1.03, radius * 1.03, 0.05, "rust", Role.METAL, {"sides": 12, "exact": true})
	if water:
		b.pillar(at + Vector3(0, high, 0), radius * 0.78, radius * 0.78, 0.012, "tank", Role.GLASS, {"sides": 12, "exact": true})

static func tyre(b: WardKit, at: Vector3, radius := 0.32) -> void:
	ring(b, at, radius, 0.1, "rubber", true)

static func lifebuoy(b: WardKit, at: Vector3, radius := 0.32) -> void:
	for i in 4:
		for half in 2:
			var from := TAU * (i + half * 0.5) / 4.0
			b.start("cloth1" if half else "sheet2", Role.TANK)
			for k in 2:
				var a := from + k * TAU / 16.0
				var c := a + TAU / 16.0
				b.tube(at + Vector3(cos(a), sin(a), 0) * radius, at + Vector3(cos(c), sin(c), 0) * radius, 0.075, 0.075, "", Role.TANK, {"sides": 8, "keep": true, "open": true, "exact": true})

static func boots(b: WardKit, at: Vector3, turn: float, paint: String) -> void:
	b.push(at.x, at.y, at.z, turn)
	for x: float in [-0.08, 0.08]:
		var on := Vector3(x, 0, 0.02 if x > 0 else -0.03)
		b.box(on + Vector3(0, 0.045, 0.05), Vector3(0.1, 0.09, 0.25), paint, Role.TANK, EXACT)
		b.pillar(on + Vector3(0, 0.05, -0.02), 0.055, 0.07, 0.27, paint, Role.TANK, {"sides": 8, "exact": true, "joined": true})
		b.pillar(on + Vector3(0, 0.3, -0.02), 0.074, 0.074, 0.03, "cloth1", Role.TANK, {"sides": 8, "exact": true})
	b.pop()

# A jar with a light in it
static func jar(b: WardKit, at: Vector3, size := 0.065, power := 0.35) -> void:
	b.pillar(at, size * 0.9, size, size * 2.1, "namber", Role.LAMP, {"sides": 8, "exact": true, "random": 0.08})
	b.pillar(at + Vector3(0, size * 2.1, 0), size * 0.8, size * 0.8, size * 0.35, "rust", Role.METAL, {"sides": 8, "exact": true})
	b.glow(at + Vector3(0, size * 2.0, 0), "namber", power, 0.08)

# A net over a wall, from its top at `at`
static func net_drape(b: WardKit, at: Vector3, wide: float, high: float) -> void:
	for i in roundi(wide / 0.16) + 1:
		var x := -wide / 2.0 + i * 0.16
		b.tube(at + Vector3(x, 0, 0), at + Vector3(x + 0.05 * sin(i * 2.0), -high * (0.86 + 0.14 * sin(i * 1.3)), 0), 0.012, 0.012, "rope", Role.CABLE, {"sides": 3})
	for i in roundi(high / 0.16):
		b.tube(at + Vector3(-wide / 2.0, -0.08 - i * 0.16, 0.005), at + Vector3(wide / 2.0, -0.1 - i * 0.16, 0.005), 0.012, 0.012, "rope", Role.CABLE, {"sides": 3})
	for i in roundi(wide / 0.4):
		b.ball(at + Vector3(-wide / 2.0 + 0.2 + i * 0.4, 0.03, 0.03), Vector3(0.07, 0.045, 0.045), "wood" if i % 2 else "rust", Role.WOOD, {"sides": 7})

static func drain(b: WardKit, at: Vector3) -> void:
	b.box(at + Vector3(0, 0.006, 0), Vector3(0.62, 0.012, 0.62), "steel", Role.METAL, EXACT)
	for i in 5:
		b.box(at + Vector3(-0.2 + i * 0.1, 0.014, 0), Vector3(0.05, 0.012, 0.46), "nboard", Role.METAL, EXACT)

static func gull(b: WardKit, at: Vector3, turn: float) -> void:
	b.push(at.x, at.y, at.z, turn)
	for x: float in [-0.035, 0.035]:
		b.tube(Vector3(x, 0, 0), Vector3(x, 0.12, 0), 0.01, 0.01, "sheet3", Role.METAL)
	b.ball(Vector3(0, 0.19, -0.02), Vector3(0.09, 0.09, 0.18), "cloth1", Role.TANK, {"sides": 8})
	b.ball(Vector3(0, 0.215, -0.07), Vector3(0.1, 0.065, 0.19), "steel", Role.TANK, {"sides": 8})
	b.ball(Vector3(0, 0.31, 0.12), Vector3(0.062, 0.062, 0.07), "cloth1", Role.TANK, {"sides": 8})
	b.tube(Vector3(0, 0.3, 0.17), Vector3(0, 0.285, 0.26), 0.02, 0.006, "sheet3", Role.TANK, {"sides": 5})
	b.pop()

# --- Kitchen and workshop ---

static func pan(b: WardKit, at: Vector3, radius: float, paint: String) -> void:  # Hung by its handle from `at`
	b.tube(at, at - Vector3(0, 0.2, 0), 0.014, 0.018, "wood2", Role.WOOD, EXACT)
	b.tube(at - Vector3(0, 0.2 + radius, 0.025), at - Vector3(0, 0.2 + radius, -0.025), radius, radius * 0.86, paint, Role.METAL, {"sides": 12, "exact": true})

static func ladle(b: WardKit, at: Vector3, long: float) -> void:
	b.tube(at, at - Vector3(0, long, 0), 0.012, 0.012, "steel", Role.METAL, EXACT)
	b.ball(at - Vector3(0, long + 0.03, -0.02), Vector3(0.055, 0.04, 0.055), "steel", Role.METAL, {"sides": 7})

static func chillies(b: WardKit, at: Vector3, long: float) -> void:
	b.tube(at, at - Vector3(0, long, 0), 0.008, 0.008, "rope", Role.CABLE, {"sides": 3})
	for i in roundi(long / 0.05):
		var a := i * 2.4
		var on := at - Vector3(0, 0.08 + i * 0.045, 0)
		b.tube(on, on + Vector3(cos(a) * 0.05, -0.085, sin(a) * 0.05), 0.02, 0.005, "nred" if i % 3 == 0 else "cloth2", Role.TANK, {"sides": 5, "exact": true})

static func dried_fish(b: WardKit, at: Vector3, long: float, paint: String) -> void:  # Hung by its tail
	b.tube(at, at - Vector3(0, 0.06, 0), 0.008, 0.008, "rope", Role.CABLE, {"sides": 3})
	b.tube(at - Vector3(0, 0.05, 0), at - Vector3(0, 0.13, 0), 0.06, 0.018, paint, Role.TANK, {"sides": 5, "exact": true})
	b.ball(at - Vector3(0, 0.12 + long / 2.0, 0), Vector3(0.055, long / 2.0, 0.03), paint, Role.TANK, {"sides": 7})

static func cup(b: WardKit, at: Vector3, paint: String) -> void:
	b.pillar(at, 0.035, 0.045, 0.085, paint, Role.TANK, {"sides": 8, "exact": true})
	b.pillar(at + Vector3(0, 0.085, 0), 0.036, 0.036, 0.004, "wood2", Role.TANK, {"sides": 8, "exact": true})

static func card(b: WardKit, at: Vector3, turn: float, paint: String) -> void:
	b.box(at + Vector3(0, 0.004, 0), Vector3(0.075, 0.006, 0.11), paint, Role.TANK, {"turn_y": turn, "exact": true})

# A picture menu: a dish to a square, no words
static func picture_menu(b: WardKit, at: Vector3, columns: int) -> void:
	const CELL := 0.36
	b.box(at, Vector3(columns * CELL + 0.1, CELL + 0.12, 0.03), "wood2", Role.WOOD, EXACT)
	for i in columns:
		var on := at + Vector3((i - (columns - 1) / 2.0) * CELL, 0, 0.018)
		b.box(on, Vector3(CELL * 0.9, CELL * 0.92, 0.012), ["cloth1", "cloth4", "frame", "sheet1"][i % 4], Role.WOOD, EXACT)
		var arc := PackedVector2Array()
		for k in 9:
			var a := PI + PI * k / 8.0
			arc.append(Vector2(on.x + cos(a) * 0.06, on.y + sin(a) * 0.06))
		WardPeriod.ribbon(b, arc, 0.11, ["cloth2", "wood2", "sheet2", "cloth1"][i % 4], on.z + 0.012, 0.0, Role.WOOD)
		b.box(on + Vector3(0, 0.01, 0.01), Vector3(0.25, 0.025, 0.008), "nboard", Role.WOOD, EXACT)
		for k in 2:
			b.box(on + Vector3(0.05 + 0.03 * k, 0.065, 0.01), Vector3(0.014, 0.17, 0.006), "wood2", Role.WOOD, {"turn_z": -0.6 - 0.12 * k, "exact": true})

# Rows of little drawers for parts, their front at +z
static func drawers(b: WardKit, at: Vector3, columns: int, rows: int, cell: Vector2) -> void:
	const PAINTS := ["cabin2", "cabin2", "586b38", "cabin2", "586b38", "tarp1", "cabin2"]
	for row in rows:
		for i in columns:
			var on := at + Vector3((i - (columns - 1) / 2.0) * cell.x, (row + 0.5) * cell.y, 0)
			b.box(on, Vector3(cell.x * 0.9, cell.y * 0.86, 0.04), PAINTS[(i * 3 + row * 5) % PAINTS.size()], Role.TANK, EXACT)
			b.box(on + Vector3(0, 0, 0.03), Vector3(cell.x * 0.32, 0.025, 0.025), "nboard", Role.METAL, EXACT)

# A board of tools, hung on a wall at z = 0
static func pegboard(b: WardKit, at: Vector3, size: Vector2) -> void:
	b.box(at, Vector3(size.x, size.y, 0.03), "sheet3", Role.WOOD, EXACT)
	b.box(at + Vector3(0, 0, 0.004), Vector3(size.x - 0.12, size.y - 0.12, 0.034), "wallB", Role.WOOD, EXACT)
	var n := roundi(size.x / 0.24)
	for i in n:
		var top := at + Vector3((i - (n - 1) / 2.0) * 0.22, size.y * 0.34, 0.045)
		match i % 4:
			0:  # A hammer
				b.box(top, Vector3(0.15, 0.06, 0.05), "steel", Role.METAL, EXACT)
				b.box(top - Vector3(0, 0.2, 0), Vector3(0.035, 0.36, 0.03), "wood", Role.WOOD, EXACT)
			1:  # A spanner
				b.box(top - Vector3(0, 0.15, 0), Vector3(0.04, 0.34, 0.025), "tank", Role.METAL, EXACT)
				ring(b, top + Vector3(0, 0.03, 0), 0.045, 0.018, "tank", true, Role.METAL, 8)
			2:  # A saw
				b.box(top - Vector3(0, 0.17, 0), Vector3(0.1, 0.34, 0.015), "steel", Role.METAL, EXACT)
				b.box(top + Vector3(0, 0.04, 0), Vector3(0.12, 0.1, 0.035), "sheet2", Role.WOOD, EXACT)
			3:  # A coil of wire
				ring(b, top - Vector3(0, 0.08, 0), 0.085, 0.022, "cloth2", true, Role.TANK, 10)
	for i in roundi(size.x / 0.2) - 1:
		b.pillar(at + Vector3(-size.x / 2.0 + 0.2 + i * 0.2, -size.y * 0.42, 0.06), 0.045, 0.045, 0.11, ["sheet1", "cloth4", "cloth2"][i % 3], Role.TANK, {"sides": 8, "exact": true})

# A machine with its lid off, somebody halfway through it
static func stripped_set(b: WardKit, at: Vector3, size: float) -> void:
	b.box(at + Vector3(0, 0.03, 0), Vector3(size, 0.06, size * 0.7), "sheet2", Role.TANK, EXACT)
	b.box(at + Vector3(0, size * 0.3, -size * 0.32), Vector3(size, size * 0.55, 0.03), "sheet2", Role.TANK, EXACT)
	b.box(at + Vector3(0, 0.07, 0), Vector3(size * 0.84, 0.02, size * 0.54), "sheet1", Role.TANK, EXACT)
	for i in 4:
		b.pillar(at + Vector3((i - 1.5) * size * 0.2, 0.08, (i % 2 - 0.5) * size * 0.2), 0.03, 0.03, 0.1 + 0.03 * (i % 3), ["namber", "steel", "cloth2", "steel"][i], Role.LAMP if i == 0 else Role.TANK, {"sides": 7, "exact": true, "random": 0.05})
	b.tube(at + Vector3(size * 0.2, 0.1, 0.05), at + Vector3(size * 0.62, 0.02, size * 0.3), 0.012, 0.012, "nred", Role.CABLE)
	b.tube(at + Vector3(size * 0.1, 0.1, 0.08), at + Vector3(size * 0.5, 0.02, size * 0.42), 0.012, 0.012, "cloth4", Role.CABLE)

# --- Furniture ---

# A fat sofa in the footprint of a plain one, its seat facing +z
static func sofa(b: WardKit, paint: String, cushions: Array, throw_paint := "") -> void:
	var role := Role.SHEET
	b.box(Vector3(0, 0.22, 0.02), Vector3(2.2, 0.26, 0.82), paint, role, EXACT)
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.35, 0.36]:
			b.pillar(Vector3(x, 0, z), 0.035, 0.05, 0.1, "wood2", Role.WOOD)
	b.box(Vector3(0, 0.6, -0.36), Vector3(2.0, 0.52, 0.22), paint, role, EXACT)
	b.tube(Vector3(-1.0, 0.86, -0.36), Vector3(1.0, 0.86, -0.36), 0.13, 0.13, paint, role, {"sides": 12, "exact": true, "joined": true})
	for x: float in [-1.07, 1.07]:
		b.box(Vector3(x, 0.32, 0.0), Vector3(0.22, 0.44, 0.88), paint, role, EXACT)
		b.tube(Vector3(x, 0.56, -0.45), Vector3(x, 0.56, 0.45), 0.13, 0.13, paint, role, {"sides": 12, "exact": true, "joined": true})
	for x: float in [-0.48, 0.48]:
		b.box(Vector3(x, 0.41, 0.09), Vector3(0.93, 0.14, 0.7), paint, role, EXACT)
		b.tube(Vector3(x - 0.465, 0.41, 0.43), Vector3(x + 0.465, 0.41, 0.43), 0.07, 0.07, paint, role, {"sides": 10, "exact": true, "joined": true})
	for i in cushions.size():
		var x: float = [-0.72, 0.68, -0.32][i]
		b.box(Vector3(x, 0.67, -0.08), Vector3(0.36, 0.34, 0.11), cushions[i], role, {"turn_x": -0.14, "turn_z": [0.12, -0.16, 0.7][i], "exact": true})
	if throw_paint != "":
		for i in 3:
			var stripe: String = [throw_paint, "cloth1", throw_paint][i]
			b.box(Vector3(0.12 + i * 0.16, 1.0, -0.36), Vector3(0.158, 0.025, 0.24), stripe, Role.CLOTH, EXACT)
			b.box(Vector3(0.12 + i * 0.16, 0.76, -0.5), Vector3(0.158, 0.48, 0.025), stripe, Role.CLOTH, EXACT)
			b.box(Vector3(0.12 + i * 0.16, 0.77, -0.225), Vector3(0.158, 0.45, 0.025), stripe, Role.CLOTH, EXACT)

static func round_table(b: WardKit, at: Vector3) -> void:
	b.pillar(at, 0.26, 0.1, 0.12, "wood2", Role.WOOD, {"sides": 14, "exact": true})
	b.pillar(at + Vector3(0, 0.1, 0), 0.07, 0.07, 0.6, "wood2", Role.WOOD, {"sides": 10, "exact": true})
	b.pillar(at + Vector3(0, 0.69, 0), 0.55, 0.55, 0.06, "wood", Role.WOOD, {"sides": 20, "exact": true})
	b.pillar(at + Vector3(0, 0.7, 0), 0.565, 0.565, 0.04, "cloth4", Role.METAL, {"sides": 20, "exact": true})

static func pouffe(b: WardKit, at: Vector3, high: float, paint: String) -> void:
	b.pillar(at, 0.15, 0.1, high * 0.3, "wood2", Role.WOOD, {"sides": 12, "exact": true})
	b.pillar(at + Vector3(0, high * 0.3, 0), 0.08, 0.17, high * 0.42, "wood", Role.WOOD, {"sides": 12, "exact": true})
	b.pillar(at + Vector3(0, high * 0.72, 0), 0.2, 0.21, high * 0.2, paint, Role.SHEET, {"sides": 14, "exact": true})
	b.pillar(at + Vector3(0, high * 0.92, 0), 0.21, 0.15, high * 0.08, paint, Role.SHEET, {"sides": 14, "exact": true, "joined": true})

# --- Growing things ---

static func tomato(b: WardKit, at: Vector3, high: float, seed_value: int) -> void:
	var r := WardRng.new(seed_value * 17 + 3)
	for side: float in [-0.16, 0.16]:
		b.tube(at + Vector3(0, 0, side), at + Vector3(0, high + 0.12, 0), 0.014, 0.012, "sheet3", Role.WOOD)
	for i in 11:
		var y := high * (0.08 + i * 0.085)
		var out := 0.2 * (1.0 - 0.6 * y / high)
		var a := i * 2.4 + r.next()
		var size := 0.075 + r.next() * 0.06
		b.ball(at + Vector3(cos(a) * out, y, sin(a) * out), Vector3(size * 1.35, size * 0.6, size), "leaf2" if r.next() < 0.5 else "leaf1", Role.LEAF, {"sides": 5, "sway": 0.06})
	for i in 5:
		var a := r.next() * TAU
		b.ball(at + Vector3(cos(a) * 0.19, high * (0.15 + r.next() * 0.55), sin(a) * 0.19), Vector3.ONE * 0.04, "b8432c" if i % 3 else "sheet3", Role.TANK, {"sides": 7})

# Long leaves from one root, leaning out
static func blades(b: WardKit, at: Vector3, high: float, count: int, paint: String, seed_value: int) -> void:
	var r := WardRng.new(seed_value * 13 + 5)
	for i in count:
		var a := TAU * i / count + r.next() * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var tall := high * (0.7 + r.next() * 0.4)
		var knee := at + out * tall * 0.22 + Vector3(0, tall * 0.7, 0)
		var tip := at + out * tall * 0.62 + Vector3(0, tall * (0.75 + r.next() * 0.2), 0)
		b.tube(at, knee, 0.025, 0.055, paint, Role.LEAF, {"sides": 4, "exact": true, "sway": 0.05})
		b.tube(knee, tip, 0.055, 0.006, paint, Role.LEAF, {"sides": 4, "exact": true, "joined": true, "sway": 0.1})

static func cabbage(b: WardKit, at: Vector3, size: float, paint: String, seed_value: int) -> void:
	b.ball(at + Vector3(0, size * 0.5, 0), Vector3(size, size * 0.7, size), paint, Role.LEAF, {"lump": 0.3, "sides": 7})
	for i in 5:
		var a := TAU * i / 5.0 + seed_value
		b.ball(at + Vector3(cos(a) * size * 0.85, size * 0.3, sin(a) * size * 0.85), Vector3(size * 0.5, size * 0.35, size * 0.5), "leaf2", Role.LEAF, {"sides": 5})

# Leaves down or along a line, with a few flowers
static func vine(b: WardKit, points: Array[Vector3], thick: float, seed_value: int, flower := "") -> void:
	var r := WardRng.new(seed_value * 7 + 1)
	for i in points.size() - 1:
		var steps := maxi(1, roundi(points[i].distance_to(points[i + 1]) / (thick * 1.25)))
		for k in steps:
			var at := points[i].lerp(points[i + 1], float(k) / steps) + Vector3(r.next() - 0.5, r.next() - 0.5, r.next() - 0.5) * thick * 0.8
			var size := thick * (0.6 + r.next() * 0.6)
			b.ball(at, Vector3(size, size * 0.75, size), "leaf1" if r.next() < 0.6 else "leaf2", Role.LEAF, {"lump": 0.35, "sides": 5, "sway": 0.03})
			if flower != "" and r.next() < 0.22:
				b.ball(at + Vector3(0, 0, size * 0.9), Vector3.ONE * 0.05, flower, Role.TANK, {"sides": 6})

static func tin_pot(b: WardKit, at: Vector3, size: float, paint: String, seed_value: int) -> void:
	WardPeriod.tin(b, at, size * 0.45, size * 0.9, paint)
	b.plant(at + Vector3(0, size * 0.75, 0), size * 1.1, seed_value)

static func watering_can(b: WardKit, at: Vector3, turn: float) -> void:
	b.push(at.x, at.y, at.z, turn)
	b.pillar(Vector3.ZERO, 0.13, 0.12, 0.24, "sheet2", Role.TANK, {"sides": 12, "exact": true})
	b.tube(Vector3(0.1, 0.06, 0), Vector3(0.34, 0.28, 0), 0.03, 0.022, "sheet2", Role.TANK, EXACT)
	b.tube(Vector3(0.33, 0.27, 0), Vector3(0.38, 0.31, 0), 0.03, 0.055, "funnel", Role.METAL, EXACT)
	b.tube(Vector3(-0.1, 0.22, 0), Vector3(-0.22, 0.17, 0), 0.016, 0.016, "sheet2", Role.TANK)
	b.tube(Vector3(-0.22, 0.17, 0), Vector3(-0.12, 0.05, 0), 0.016, 0.016, "sheet2", Role.TANK)
	b.pop()

static func windsock(b: WardKit, at: Vector3) -> void:
	for i in 5:
		var from := Vector3(0.2 + i * 0.24, -0.03 * i * i * 0.5, 0)
		b.tube(at + from, at + Vector3(0.44 + i * 0.24, -0.03 * (i + 1) * (i + 1) * 0.5, 0), 0.17 - i * 0.02, 0.15 - i * 0.02, "sheet2" if i % 2 == 0 else "cloth1", Role.CLOTH, {"sides": 9, "open": true, "exact": true, "sway": 0.1 * i})
	b.tube(at, at + Vector3(0.2, 0, 0), 0.015, 0.015, "steel")

static func aerial(b: WardKit, at: Vector3, high: float, turn: float) -> void:
	b.push(at.x, at.y, at.z, turn)
	b.pillar(Vector3.ZERO, 0.03, 0.025, high, "steel")
	b.tube(Vector3(-0.5, high * 0.92, 0), Vector3(0.5, high * 0.92, 0), 0.015, 0.015, "steel")
	for i in 6:
		var long := 0.34 - i * 0.035
		b.tube(Vector3(-0.45 + i * 0.18, high * 0.92, -long), Vector3(-0.45 + i * 0.18, high * 0.92, long), 0.012, 0.012, "steel")
	b.pop()
