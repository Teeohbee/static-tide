class_name LeftToRot
extends RefCounted
# Washline's roofs. People lived up here as they do at Home, and then they stopped

const Role := WardPalette.Role
const EXACT := {"exact": true}
const RAGS := ["8f866f", "6f6353", "5f6a68", "7d5a48", "a09478"]
const BAR := Vector3(-393.3, 2.21, 97.0)
const FACING := 2.71
const LAST_BULB := 4
const STANDS_CLEAR := 0.9  # A roof lower than this has had everything washed off it

# What's left on any one of them
static func roof(kit: WardKit, at: Vector2, top: float, r: WardRng) -> void:
	kit.push(at.x, top, at.y, r.next() * TAU)
	if top > STANDS_CLEAR:
		_wreckage(kit, r)
	if r.next() < 0.6:
		kit.tube(Vector3(-2.0, 0, 1.4), Vector3(-2.0 + r.next() * 2.4, 3.2 + r.next() * 1.4, 1.6), 0.07, 0.05, "wood2", Role.WOOD)
	for i in 2 if top > STANDS_CLEAR else 1:
		kit.plant(Vector3((r.next() - 0.5) * 6.0, -0.1, (r.next() - 0.5) * 5.0), 0.5 + r.next() * 0.7, int(r.next() * 900.0))
	kit.pop()

static func _wreckage(kit: WardKit, r: WardRng) -> void:
	match int(r.next() * 5.0):
		0: _fallen_in_hut(kit, r)
		1: _bed(kit, Vector3(0, 0, 0.6), 3.2, r)
		2: _torn_canvas(kit, r)
		3: _tipped_tank(kit)
		4:
			kit.push(0.4, 0.75, 0, 0.4, -PI / 2.0 + 0.1)
			HomeProps.sofa(kit, r.pick(RAGS), [])
			kit.pop()

static func _fallen_in_hut(kit: WardKit, r: WardRng) -> void:
	kit.box(Vector3(0, 1.1, -1.2), Vector3(3.4, 2.2, 0.16), "wood2", Role.WOOD, EXACT)
	kit.box(Vector3(-1.6, 0.8, 0), Vector3(0.16, 1.6, 2.4), "sheet1", Role.SHEET, EXACT)
	kit.box(Vector3(1.7, 0.45, 0.2), Vector3(0.16, 0.9, 1.8), "sheet1", Role.SHEET, EXACT)
	kit.box(Vector3(0.2, 1.25, 0.1), Vector3(3.8, 0.1, 2.9), "rust", Role.SHEET, {"turn_x": 0.55 + r.next() * 0.2, "turn_z": -0.2, "exact": true})
	kit.plant(Vector3(0.7, 0.3, 1.2), 0.9, 5)

static func _bed(kit: WardKit, at: Vector3, long: float, r: WardRng) -> void:
	kit.box(at + Vector3(0, 0.21, 0), Vector3(long, 0.42, 0.9), "wood2", Role.WOOD, {"turn_z": 0.03})
	for i in int(long * 1.6):
		var on := at + Vector3((r.next() - 0.5) * long * 1.15, 0.3, (r.next() - 0.5) * 1.3)
		if i % 3 == 0:
			HomeProps.blades(kit, on, 1.0 + r.next() * 0.6, 7, "8a7d4a", i)
		else:
			kit.plant(on, 0.8 + r.next() * 0.6, i + int(at.x * 10.0))

static func _torn_canvas(kit: WardKit, r: WardRng) -> void:
	for post: Array in [[Vector3(-2, 0, -1), Vector3(-1.9, 3.1, -1)], [Vector3(2, 0, -1), Vector3(2.5, 2.8, -0.8)], [Vector3(-2, 0, 1.4), Vector3(-2.2, 2.6, 1.5)]]:
		kit.tube(post[0], post[1], 0.08, 0.07, "wood2", Role.WOOD)
	kit.box(Vector3(-0.6, 2.7, 0), Vector3(2.6, 0.07, 2.4), "8d5a34", Role.SHEET, {"turn_z": -0.25, "turn_x": 0.15, "exact": true})
	rags(kit, Vector3(-1.9, 3.0, -1), Vector3(2.5, 2.7, -0.8), 0.3, r)

static func _tipped_tank(kit: WardKit) -> void:
	kit.push(0, 0.7, 0, 0.6, 0, 1.35)
	kit.pillar(Vector3(0, -1.2, 0), 0.85, 0.82, 1.9, "tank", Role.TANK, {"sides": 12})
	for y: float in [-0.8, 0.2]:
		kit.pillar(Vector3(0, y, 0), 0.88, 0.88, 0.08, "rust", Role.METAL, {"sides": 12})
	kit.pop()
	for i in 3:
		kit.tube(Vector3(1.4 + i * 0.5, 0, -0.6), Vector3(1.2 + i * 0.6, 1.0 - i * 0.3, -0.2), 0.06, 0.06, "rust")

static func rags(kit: WardKit, a: Vector3, b: Vector3, sag: float, r: WardRng) -> void:
	kit.cable(a, b, sag, 0.015, "rope", 8)
	var turn := -atan2(b.z - a.z, b.x - a.x)
	var count := int(a.distance_to(b) / 2.2)
	for i in count:
		if r.next() < 0.55:
			kit.cloth(kit.along_cable(a, b, sag, (i + r.next()) / count), 0.25 + r.next() * 0.6, 0.5 + r.next() * 1.1, r.pick(RAGS), {"turn_y": turn, "sway": 0.7})

# A line with its washing still out, or one that has snapped and trails in the water
static func washing_line(kit: WardKit, a: Vector3, b: Vector3, seed_value: int) -> void:
	var r := WardRng.new(seed_value)
	for end: Vector3 in [a, b]:
		kit.tube(end - Vector3((r.next() - 0.5) * 1.4, 2.6, (r.next() - 0.5) * 1.4), end, 0.08, 0.06, "wood2", Role.WOOD)
	if r.next() < 0.45:
		var out := (b - a).normalized()
		var fell := Vector3(a.x, -0.3, a.z) + Vector3(out.x, 0, out.z) * minf(8.0, a.distance_to(b) * 0.5)
		rags(kit, a, fell, 0.5, r)
	else:
		rags(kit, a, b, 1.3, r)

# Home's own roof, had nobody stayed: the bar, the garden over the penthouse, the canvas and the string of bulbs
static func bar(kit: WardKit) -> void:
	var r := WardRng.new(31)
	kit.push(BAR.x, BAR.y, BAR.z, FACING)
	_penthouse(kit, r)
	_counter(kit, r)
	kit.push(0.4, 0.42, 2.3, 0.5, 0.0, 0.5)
	HomeProps.sofa(kit, "6b3a30", ["8f866f"])
	kit.pop()
	for stool: Array in [[Vector3(2.6, 0.18, 1.5), 1.5], [Vector3(4.0, 0.0, 1.0), 0.0], [Vector3(4.9, 0.18, 1.9), -1.5]]:
		kit.push(stool[0].x, stool[0].y, stool[0].z, 0.7, 0, stool[1])
		HomeProps.pouffe(kit, Vector3.ZERO, 0.7, "6b3a30")
		kit.pop()
	HomeProps.puddle(kit, Vector3(2.0, 0.03, 2.9), Vector2(1.3, 0.5), 4)
	HomeProps.gull(kit, Vector3(4.2, 3.0, -1.0), 2.0)
	for piece: Array in [[-5.2, 2.0], [-1.6, 3.0], [3.6, 2.2]]:
		kit.box(Vector3(piece[0], 0.25, 3.4), Vector3(piece[1], 0.5, 0.3), "wallC", Role.WALL, {"turn_z": 0.04})
	for i in 7:
		kit.plant(Vector3(-5.6 + i * 1.8 + r.next(), -0.1, 3.0 - r.next() * 0.8), 0.6 + r.next() * 0.5, i + 40)
	_bulbs(kit)
	kit.pop()

static func _penthouse(kit: WardKit, r: WardRng) -> void:
	kit.box(Vector3(-3.7, 1.4, -0.9), Vector3(4.6, 2.8, 3.4), "wallB", Role.WALL, EXACT)
	kit.box(Vector3(-3.7, 2.9, -0.9), Vector3(5.0, 0.2, 3.8), "slab", Role.WALL, EXACT)
	kit.box(Vector3(-4.6, 1.5, 0.82), Vector3(1.5, 1.3, 0.1), "nboard", Role.TANK, EXACT)
	for i in 3:
		kit.box(Vector3(-4.6, 1.1 + i * 0.42, 0.9), Vector3(1.9, 0.2, 0.06), "wood", Role.WOOD, {"turn_z": [0.1, -0.16, 0.05][i], "exact": true})
	kit.box(Vector3(-2.5, 1.05, 0.82), Vector3(1.0, 2.1, 0.1), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(-1.75, 1.0, 1.2), Vector3(0.95, 2.0, 0.08), "hull2", Role.WOOD, {"turn_y": -0.9, "turn_z": 0.09, "exact": true})
	_bed(kit, Vector3(-3.9, 3.0, -0.2), 3.8, r)
	_bed(kit, Vector3(-3.6, 3.0, -1.6), 3.2, r)
	for i in 9:
		HomeProps.blades(kit, Vector3(-5.6 + i * 0.47, 3.3, -0.2 - (i % 3) * 0.6), 1.3 + (i % 4) * 0.25, 7, ["8a7d4a", "leaf2", "6f6a3c"][i % 3], i + 9)
	for i in 5:
		var x := -5.7 + i * 0.95
		HomeProps.vine(kit, [Vector3(x, 3.0, 1.0), Vector3(x + 0.2, 2.6 - fposmod(i * 0.77, 1.6), 1.02)] as Array[Vector3], 0.2, i)
	for i in 4:
		kit.box(Vector3(-5.9 + i * 1.2, 3.5, 0.9), Vector3(0.08, 1.0, 0.08), "wood2", Role.METAL, {"turn_z": 0.3 if i == 2 else 0.0})
	kit.tube(Vector3(-5.9, 4.0, 0.9), Vector3(-3.4, 3.7, 1.0), 0.035, 0.035, "steel")
	HomeProps.aerial(kit, Vector3(-5.6, 3.0, -2.2), 2.4, 0.5)

static func _counter(kit: WardKit, r: WardRng) -> void:
	kit.push(3.4, 0, -1.0)
	kit.box(Vector3(0, 1.35, -1.6), Vector3(5.2, 2.7, 0.16), "wood", Role.WOOD, EXACT)
	kit.box(Vector3(-2.5, 1.35, -0.7), Vector3(0.16, 2.7, 1.8), "wood2", Role.WOOD, EXACT)
	kit.box(Vector3(-0.9, 0.52, 0.5), Vector3(3.2, 1.04, 0.6), "wood", Role.WOOD, EXACT)
	kit.box(Vector3(1.7, 0.4, 0.7), Vector3(2.0, 0.1, 0.75), "frame", Role.WOOD, {"turn_z": -0.42, "exact": true})
	kit.box(Vector3(-0.9, 1.08, 0.5), Vector3(3.3, 0.08, 0.75), "frame", Role.WOOD, EXACT)
	WardPeriod.stripes(kit, Vector3(-0.9, 0.78, 0.82), 3.1, 0.16)
	for shelf in 2:
		kit.box(Vector3(-0.3, 1.45 + shelf * 0.5, -1.4), Vector3(4.2, 0.05, 0.3), "wood2", Role.WOOD, {"turn_z": shelf * 0.12, "exact": true})
	for i in 5:
		if r.next() < 0.7:
			WardPeriod.tin(kit, Vector3(-2.1 + i * 0.5, 1.48, -1.4), 0.08, 0.2, r.pick(RAGS))
	kit.box(Vector3(0.2, 2.5, -0.2), Vector3(5.8, 0.12, 3.4), "8d5a34", Role.SHEET, {"turn_x": 0.1, "turn_z": -0.2, "exact": true})
	kit.push(-0.5, 2.55, 1.6, 0, 0, -0.42)
	kit.box(Vector3.ZERO, Vector3(2.7, 0.75, 0.08), "nboard", Role.WOOD, EXACT)
	kit.neon_text("SOUP", Vector3(-1.05, -0.23, 0.09), 0.46, "nred", {"dead": [0, 1, 2, 3], "comes_on": 0.05})
	kit.pop()
	kit.pop()

static func _bulbs(kit: WardKit) -> void:
	var near := Vector3(-1.0, 4.5, 2.6)
	var fallen := Vector3(5.8, 3.6, 2.4)
	kit.tube(Vector3(-1.2, 0, 2.7), near, 0.08, 0.07, "wood2", Role.WOOD)
	kit.tube(Vector3(5.2, 0, 2.6), fallen, 0.08, 0.07, "wood2", Role.WOOD)
	for run: Array in [[near, fallen, 9, 0.9], [fallen, Vector3(8.6, -2.5, 4.6), 5, 0.3], [Vector3(-5.9, 4.0, 0.9), near, 5, 0.6]]:
		kit.cable(run[0], run[1], run[3], 0.025, "cable")
		for i: int in run[2]:
			var at := kit.along_cable(run[0], run[1], run[3], (i + 0.5) / run[2]) - Vector3(0, 0.17, 0)
			var is_lit: bool = i == LAST_BULB and run[0] == near
			kit.ball(at, Vector3(0.13, 0.17, 0.13) * (1.3 if is_lit else 1.0), "f0a648" if is_lit else "5a5248", Role.NEON if is_lit else Role.TANK, {"sides": 6, "random": 0.05})
