class_name NightLandmarks
extends RefCounted
# The few lights out over the drowned ward worth steering for. Drawn into NightKit; what they light is in night_lights.gdshaderinc

const Role := WardPalette.Role
const EXACT := {"exact": true}
const FROM_DUSK := 0.05
const FLICKERS := 0.806  # Where the neon shader looks for a failing tube
const MACHINE := Vector2(-117.4, 50.4)
const STREET := Vector2(-162.0, 62.0)
const SHRINE := Vector2(-300.0, -18.0)
const BUS := Vector2(-201.0, 286.5)
const HOUSE := Vector2(-393.3, 96.1)
const ALL: Array[Vector2] = [MACHINE, STREET, SHRINE, BUS, HOUSE]

static func draw(kit: NightKit) -> void:
	for sight: Array in [["machine", _machine], ["street", _street], ["bus", _bus], ["house", _house]]:
		kit.begin_part("sight_" + sight[0])
		(sight[1] as Callable).call(kit)
		kit.end_part()

# A lit pane, or a dark one if its lamp has gone
static func _pane(kit: NightKit, at: Vector3, size: Vector3, paint: String, is_out := false) -> void:
	kit.box(at, size, "nboard" if is_out else paint, Role.TANK if is_out else Role.NEON, {"exact": true, "random": FROM_DUSK})

static func _tube(kit: NightKit, a: Vector3, b: Vector3, paint: String, fails := false) -> void:
	kit.tube(a, b, 0.09, 0.09, paint, Role.NEON, {"exact": true, "random": FLICKERS if fails else FROM_DUSK})

# A paper lantern on its cord, hung from `from`
static func _paper_lantern(kit: NightKit, from: Vector3, drop: float, size: float) -> void:
	var middle := from - Vector3(0, drop, 0)
	kit.pillar(middle, 0.03, 0.03, drop, "nboard", Role.WOOD, EXACT)
	kit.ball(middle, Vector3(size, size * 1.2, size), "nred", Role.NEON, {"sides": 10, "random": FROM_DUSK})
	for end: float in [-1.15, 1.0]:
		kit.pillar(middle + Vector3(0, end * size, 0), size * 0.5, size * 0.5, size * 0.2, "nboard", Role.TANK, {"sides": 8, "exact": true})

# Head bowed against the glass
static func _person(kit: NightKit, at: Vector3) -> void:
	kit.ball(at + Vector3(0.09, 0.5, 0), Vector3(0.15, 0.18, 0.06), "nboard", Role.TANK, {"sides": 8})
	kit.box(at + Vector3(0.03, 0.3, 0), Vector3(0.13, 0.2, 0.08), "nboard", Role.TANK, EXACT)
	kit.box(at + Vector3(0, -0.12, 0), Vector3(0.56, 0.5, 0.08), "nboard", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		kit.ball(at + Vector3(side * 0.2, 0.13, 0), Vector3(0.17, 0.13, 0.05), "nboard", Role.TANK, {"sides": 8})

static func _cat(kit: NightKit, at: Vector3) -> void:
	kit.ball(at, Vector3(0.18, 0.26, 0.06), "nboard", Role.TANK, {"sides": 8})
	kit.ball(at + Vector3(0, 0.33, 0), Vector3(0.14, 0.12, 0.06), "nboard", Role.TANK, {"sides": 8})
	for side: float in [-1.0, 1.0]:
		kit.pillar(at + Vector3(side * 0.09, 0.39, 0), 0.06, 0.005, 0.15, "nboard", Role.TANK, {"sides": 4, "exact": true})
	kit.tube(at + Vector3(0.12, -0.2, 0), at + Vector3(0.36, -0.14, 0), 0.045, 0.04, "nboard", Role.TANK, EXACT)
	kit.tube(at + Vector3(0.36, -0.14, 0), at + Vector3(0.4, 0.08, 0), 0.04, 0.03, "nboard", Role.TANK, EXACT)

# A drinks machine still plugged into something, on a roof just under the water
static func _machine(kit: NightKit) -> void:
	kit.push(MACHINE.x, -1.2, MACHINE.y, 0.75)
	kit.box(Vector3(0.3, 0.4, 0), Vector3(5.4, 1.8, 3.4), "wallC", Role.WALL)
	kit.push(0, 1.3, 0, 0, 0, 0.05)
	kit.box(Vector3(0, 1.5, 0), Vector3(1.6, 3.0, 1.1), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 2.72, 0.56), Vector3(1.5, 0.5, 0.05), "nboard", Role.TANK, EXACT)
	kit.neon_text("COLD", Vector3(-0.51, 2.54, 0.63), 0.36, "nred", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.035, "failing": [2]})
	_pane(kit, Vector3(-0.12, 1.75, 0.55), Vector3(1.2, 1.3, 0.04), "ffe2ae")
	for row in 3:
		kit.box(Vector3(-0.12, 1.16 + row * 0.42, 0.62), Vector3(1.2, 0.05, 0.14), "steel", Role.TANK, EXACT)
		for i in 5:
			if (row * 5 + i) % 7 != 3:
				kit.pillar(Vector3(-0.62 + i * 0.25, 1.18 + row * 0.42, 0.64), 0.075, 0.05, 0.3, ["nred", "sheet1", "cloth4", "cloth3"][(i + row) % 4], Role.TANK, {"sides": 7, "exact": true})
	kit.box(Vector3(0.65, 1.7, 0.57), Vector3(0.18, 0.9, 0.06), "steel", Role.TANK, EXACT)
	kit.box(Vector3(-0.1, 0.55, 0.57), Vector3(1.0, 0.36, 0.06), "nboard", Role.TANK, EXACT)
	kit.pop()
	for i in 2:
		kit.box(Vector3(1.6, 1.6 + i * 0.5, -0.3), Vector3(0.9, 0.46, 0.7), ["sheet3", "cloth3"][i], Role.TANK, {"turn_y": i * 0.3 + 0.1})
	kit.box(Vector3(-1.5, 1.95, 0.7), Vector3(0.6, 0.08, 0.6), "cloth2", Role.TANK, EXACT)
	for leg: Vector2 in [Vector2(-0.24, -0.24), Vector2(0.24, -0.24), Vector2(0.24, 0.24), Vector2(-0.24, 0.24)]:
		kit.pillar(Vector3(-1.5 + leg.x, 1.3, 0.7 + leg.y), 0.04, 0.03, 0.64, "cloth2", Role.TANK, EXACT)
	kit.tube(Vector3(2.6, 1.0, -0.9), Vector3(2.2, 7.0, -0.9), 0.12, 0.08, "wood2", Role.WOOD)
	kit.box(Vector3(1.7, 6.5, -0.7), Vector3(1.6, 0.09, 0.09), "wood2", Role.WOOD)
	kit.cable(Vector3(2.2, 6.6, -0.9), Vector3(0, 4.3, 0), 0.5)
	_paper_lantern(kit, Vector3(1.1, 6.5, -0.7), 0.7, 0.44)
	kit.pop()

# Shop signs still lit on the roofs under the way out, leaning back to be read on the way west
static func _street(kit: NightKit) -> void:
	for sign_of: Array in [["SOUP", -146.0, 48.0, 4.6, "npink", 0.10, 9], ["BATHS", -172.0, 79.0, 4.6, "namber", -0.10, 9], ["HOTEL", -194.0, 45.0, 4.6, "nred", 0.06, 1]]:
		var text: String = sign_of[0]
		var high: float = sign_of[3]
		var wide := text.length() * high * 0.86
		kit.push(sign_of[1], -3.2, sign_of[2], PI / 2.0 + float(sign_of[5]), -PI / 2.0 + 0.55)
		kit.box(Vector3(0, 0, -0.4), Vector3(wide + 1.4, high + 1.4, 0.2), "wallC", Role.WALL, EXACT)
		kit.neon_text(text, Vector3(-wide / 2.0 + high * 0.08, -high / 2.0, 0), high, sign_of[4], {"comes_on": 0.55, "slick": true, "radius": 0.15, "dead": [sign_of[6]]})
		kit.pop()

# The last one home, with somebody still waiting on it
static func _bus(kit: NightKit) -> void:
	kit.push(BUS.x, 1.1, BUS.y, PI + 0.3, 0.0, 0.03)
	kit.box(Vector3(0, 1.0, 0), Vector3(12.0, 1.3, 2.9), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 1.7, 0), Vector3(12.06, 0.14, 2.96), "cloth1", Role.TANK, EXACT)
	kit.box(Vector3(-0.1, 2.4, 0), Vector3(11.5, 1.4, 2.7), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(0, 3.45, 0), Vector3(11.9, 0.9, 2.86), "cloth1", Role.TANK, EXACT)
	kit.box(Vector3(0, 3.98, 0), Vector3(11.2, 0.2, 2.4), "cloth3", Role.TANK, EXACT)
	kit.box(Vector3(2.5, 4.2, 0), Vector3(2.0, 0.35, 1.5), "steel", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var x := -4.9 + i * 1.5
			if i == 5:
				kit.box(Vector3(x, 1.75, side * 1.44), Vector3(1.15, 2.6, 0.1), "cloth3", Role.TANK, EXACT)
				_pane(kit, Vector3(x, 2.3, side * 1.5), Vector3(0.8, 1.1, 0.05), "c8681e")
				continue
			_pane(kit, Vector3(x, 2.4, side * 1.36), Vector3(1.25, 1.1, 0.05), "c8681e", i in [1, 4])
			kit.box(Vector3(x - 0.35, 2.0, side * 1.4), Vector3(0.5, 0.42, 0.06), "nboard", Role.TANK, EXACT)
		_person(kit, Vector3(-1.95, 2.2, side * 1.42))
		for x: float in [-3.9, 4.0]:
			kit.tube(Vector3(x, 0.5, side * 1.25), Vector3(x, 0.5, side * 1.52), 0.62, 0.62, "rubber", Role.TANK, {"sides": 14, "exact": true})
			kit.tube(Vector3(x, 0.5, side * 1.5), Vector3(x, 0.5, side * 1.56), 0.26, 0.26, "steel", Role.TANK, {"sides": 10, "exact": true})
		kit.box(Vector3(-0.8, 3.6, side * 1.46), Vector3(6.4, 0.94, 0.12), "nboard", Role.TANK, EXACT)
	kit.neon_text("LAST BUS", Vector3(-3.65, 3.27, 1.58), 0.68, "namber", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.06, "gap": 1.05})
	for end: float in [-1.0, 1.0]:
		_pane(kit, Vector3(end * 5.72, 2.4, 0), Vector3(0.08, 1.1, 2.2), "a86a30")
		for z: float in [-1.1, 1.1]:
			kit.ball(Vector3(end * 6.03, 1.1, z), Vector3.ONE * 0.22, "namber", Role.NEON, {"sides": 8, "random": FLICKERS})
	kit.pop()

# Somebody never left
static func _house(kit: NightKit) -> void:
	const TOP := 2.2
	kit.push(HOUSE.x, TOP, HOUSE.y, PI - 0.17)
	kit.box(Vector3(0, 1.4, 0), Vector3(5.4, 2.8, 3.6), "cloth3", Role.WALL, EXACT)
	kit.box(Vector3(0, 2.95, 0.2), Vector3(6.2, 0.2, 4.6), "rust", Role.SHEET, {"turn_x": 0.08, "exact": true})
	kit.box(Vector3(2.0, 3.5, 0.2), Vector3(1.4, 1.0, 1.4), "sheet1", Role.TANK)
	for at: Vector3 in [Vector3(-1.4, 1.5, 1.82), Vector3(-1.4, 1.5, -1.82), Vector3(1.4, 1.5, -1.82), Vector3(-2.72, 1.5, 0.2), Vector3(2.72, 1.5, 0.2)]:
		kit.push(at.x, at.y, at.z, 0.0 if absf(at.x) < 2.0 else PI / 2.0)
		_pane(kit, Vector3.ZERO, Vector3(1.3, 1.1, 0.06), "cc701c")
		kit.box(Vector3.ZERO, Vector3(0.07, 1.1, 0.12), "wood2", Role.WOOD, EXACT)
		for y: float in [0.12, 0.56]:
			kit.box(Vector3(0, y, 0), Vector3(1.4, 0.07, 0.14), "wood2", Role.WOOD, EXACT)
		kit.box(Vector3(0, -0.6, 0), Vector3(1.6, 0.1, 0.3), "wood2", Role.WOOD, EXACT)
		kit.pop()
	for side: float in [-1.0, 1.0]:
		_cat(kit, Vector3(-1.74, 1.23, side * 1.92))
	kit.box(Vector3(1.3, 1.1, 1.83), Vector3(1.0, 2.1, 0.08), "cloth2", Role.WOOD, EXACT)
	_paper_lantern(kit, Vector3(2.4, 2.85, 2.2), 0.5, 0.26)
	kit.pillar(Vector3(-2.1, 2.9, -1.0), 0.12, 0.12, 1.3, "rust")
	kit.pop()
	var pole := Vector3(HOUSE.x + 3.5, TOP, HOUSE.y - 1.0)
	kit.pillar(pole, 0.09, 0.07, 5.0, "wood2", Role.WOOD)
	for far: Vector3 in [Vector3(-377.8, 4.7, 106.7), Vector3(-403.8, 5.2, 100.8)]:
		_bulbs(kit, pole + Vector3(0, 4.8, 0), far)
		kit.pillar(Vector3(far.x, 1.5, far.z), 0.08, 0.06, far.y - 1.4, "wood2", Role.WOOD)
	_bulbs(kit, Vector3(-377.8, 4.7, 106.7), Vector3(-366.5, 4.4, 107.6))
	kit.pillar(Vector3(-366.5, 1.5, 107.6), 0.08, 0.06, 2.9, "wood2", Role.WOOD)

static func _bulbs(kit: NightKit, a: Vector3, b: Vector3) -> void:
	const SAG := 0.9
	kit.cable(a, b, SAG, 0.03, "rope")
	var count := int(a.distance_to(b) / 1.7)
	for i in range(1, count):
		var at := WardMesher.along_cable(a, b, SAG, float(i) / count)
		kit.pillar(at - Vector3(0, 0.12, 0), 0.05, 0.05, 0.14, "nboard", Role.TANK, EXACT)
		kit.ball(at - Vector3(0, 0.2, 0), Vector3(0.12, 0.15, 0.12), "nred" if i % 5 == 2 else "d07a20", Role.NEON, {"sides": 6, "random": FROM_DUSK})

# On its mound, facing the way out. Somebody still rows over to light it
static func shrine(kit: NightKit, mound: PackedVector2Array) -> void:
	kit.block(mound, -5.0, 1.0, "wallC")
	var r := WardRng.new(7)
	for i in 26:
		var edge := i % mound.size()
		var at := mound[edge].lerp(mound[(edge + 1) % mound.size()], r.next())
		kit.ball(Vector3(at.x, 0.1, at.y), Vector3(1.2 + r.next() * 1.6, 0.7 + r.next(), 1.2 + r.next()), "wallC", Role.WALL, {"sides": 6, "lump": 0.3})
	kit.push(SHRINE.x, 1.0, SHRINE.y)
	for step in 4:
		kit.box(Vector3(0, 0.35 + step * 0.7, -1.0 - step), Vector3(15.0 - step * 2.2, 0.7, 13.0 - step * 2.5), "slab")
	kit.box(Vector3(0, 4.3, -5.0), Vector3(4.2, 2.6, 3.0), "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		_pane(kit, Vector3(side * 1.5, 4.3, -3.47), Vector3(0.7, 1.7, 0.06), "b85c1a")
		kit.box(Vector3(side * 1.5, 4.3, -3.42), Vector3(0.07, 1.7, 0.08), "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 1.5, 6.1, -5.0), Vector3(3.7, 0.25, 4.6), "hull2", Role.WOOD, {"turn_z": side * -0.5, "exact": true})
		kit.pillar(Vector3(side * 3.4, 0, 8.0), 0.42, 0.34, 7.8, "hull", Role.WOOD)
		kit.pillar(Vector3(side * 3.4, 0, 8.0), 0.6, 0.55, 0.6, "nboard", Role.WOOD)
		_tube(kit, Vector3(side * 3.4, 0.7, 8.5), Vector3(side * 3.4, 5.9, 8.5), "nred")
		kit.push(side * 5.9, 0, 6.6, 0, 0, 0.0 if side < 0.0 else 0.14)
		kit.pillar(Vector3.ZERO, 0.5, 0.36, 1.6, "slab", Role.WALL, {"sides": 6})
		_pane(kit, Vector3(0, 1.95, 0), Vector3(0.6, 0.6, 0.6), "c8681e", side > 0.0)
		kit.pillar(Vector3(0, 2.25, 0), 0.85, 0.2, 0.5, "slab", Role.WALL, {"sides": 6})
		kit.pop()
	for i in 12:
		var a := (i - 6) * 0.94
		var b := (i - 5) * 0.94
		var from := Vector3(a, 7.6 + a * a * 0.026, 8.0)
		var to := Vector3(b, 7.6 + b * b * 0.026, 8.0)
		kit.tube(from, to, 0.38, 0.38, "hull", Role.WOOD, EXACT)
		_tube(kit, from + Vector3(0, 0, 0.5), to + Vector3(0, 0, 0.5), "nred")
	kit.box(Vector3(0, 6.1, 8.0), Vector3(7.8, 0.45, 0.45), "hull", Role.WOOD)
	_paper_lantern(kit, Vector3(0, 5.9, 8.0), 1.3, 0.62)
	for i in 5:
		kit.pillar(Vector3(-1.2 + i * 0.55, 0.7, 5.8), 0.13, 0.16, 0.24, ["cloth1", "cloth2", "cloth1", "cloth4", "cloth3"][i], Role.TANK, {"sides": 7})
	kit.pop()
	kit.push(SHRINE.x + 8.5, 0.1, SHRINE.y + 13.6, 1.2)
	kit.box(Vector3(0, 0.0, 0), Vector3(3.4, 0.4, 1.2), "sheet1", Role.WOOD)
	for side: float in [-0.6, 0.6]:
		kit.box(Vector3(0, 0.3, side), Vector3(3.8, 0.5, 0.1), "sheet1", Role.WOOD, EXACT)
	kit.box(Vector3(0, 0.4, 0), Vector3(0.5, 0.08, 1.2), "wood", Role.WOOD, EXACT)
	kit.tube(Vector3(-1.5, 0.6, 0.3), Vector3(1.6, 0.5, -0.4), 0.05, 0.05, "wood", Role.WOOD, EXACT)
	kit.pop()
