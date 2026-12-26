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
