class_name NightLandmarks
extends RefCounted
# The few lights out over the drowned ward worth steering for. Drawn into NightKit; what they light is in night_lights.gdshaderinc

const Role := WardPalette.Role
const EXACT := {"exact": true}
const FROM_DUSK := 0.05
const FLICKERS := 0.806  # Where the neon shader looks for a failing tube
const MACHINE := Vector2(-117.4, 50.4)
const STREET := DrownedStreet.MIDDLE
const TEMPLE := Vector2(-300.0, -18.0)
const BUS := Vector2(-201.0, 286.5)
const ROOFS := Vector2(LeftToRot.BAR.x, LeftToRot.BAR.z)
const ALL: Array[Vector2] = [MACHINE, STREET, TEMPLE, BUS, ROOFS]

static func draw(kit: NightKit) -> void:
	for sight: Array in [["machine", _machine], ["street", DrownedStreet.draw], ["temple", TempleTop.draw.bind(TEMPLE)], ["bus", _bus], ["roofs", LeftToRot.bar]]:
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
				_pane(kit, Vector3(x, 2.3, side * 1.5), Vector3(0.8, 1.1, 0.05), "cc7426")
				continue
			_pane(kit, Vector3(x, 2.4, side * 1.36), Vector3(1.25, 1.1, 0.05), "cc7426", i in [1, 4])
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
