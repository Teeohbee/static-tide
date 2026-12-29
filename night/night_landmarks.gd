class_name NightLandmarks
extends RefCounted
# What stood here before the water came and still shows a light worth steering for. Drawn into NightKit; what they light is in night_lights.gdshaderinc

const Role := WardPalette.Role
const EXACT := {"exact": true}
const FROM_DUSK := 0.05
const FLICKERS := 0.806  # Where the neon shader looks for a failing tube
const MACHINE := Vector2(-117.4, 50.4)
const MACHINE_TURN := 0.75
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

# A paper lantern on its cord, hung from `from`
static func _paper_lantern(kit: NightKit, from: Vector3, drop: float, size: float) -> void:
	var middle := from - Vector3(0, drop, 0)
	kit.pillar(middle, 0.03, 0.03, drop, "nboard", Role.WOOD, EXACT)
	kit.ball(middle, Vector3(size, size * 1.2, size), "nred", Role.NEON, {"sides": 10, "random": FROM_DUSK})
	for end: float in [-1.15, 1.0]:
		kit.pillar(middle + Vector3(0, end * size, 0), size * 0.5, size * 0.5, size * 0.2, "nboard", Role.TANK, {"sides": 8, "exact": true})

# A drinks machine still plugged into something, on the last dry bit of its roof
static func _machine(kit: NightKit) -> void:
	kit.push(MACHINE.x, -0.6, MACHINE.y, MACHINE_TURN)
	kit.box(Vector3(0.3, 0.4, 0), Vector3(5.4, 1.8, 3.4), "wallC", Role.WALL)
	kit.push(0, 1.3, 0, 0, 0, 0.05)
	kit.box(Vector3(0, 1.5, 0), Vector3(1.6, 3.0, 1.1), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 2.72, 0.56), Vector3(1.5, 0.5, 0.05), "nboard", Role.TANK, EXACT)
	kit.neon_text("COLD", Vector3(-0.51, 2.54, 0.63), 0.36, "nred", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.035, "failing": [2]})
	kit.box(Vector3(-0.12, 1.75, 0.55), Vector3(1.2, 1.3, 0.04), "ffe2ae", Role.NEON, {"exact": true, "random": FROM_DUSK})
	for row in 3:
		kit.box(Vector3(-0.12, 1.16 + row * 0.42, 0.62), Vector3(1.2, 0.05, 0.14), "steel", Role.TANK, EXACT)
		for i in 5:
			if (row * 5 + i) % 7 != 3:
				kit.pillar(Vector3(-0.62 + i * 0.25, 1.18 + row * 0.42, 0.64), 0.075, 0.05, 0.3, ["nred", "sheet1", "cloth4", "cloth3"][(i + row) % 4], Role.TANK, {"sides": 7, "exact": true})
	kit.box(Vector3(0.65, 1.7, 0.57), Vector3(0.18, 0.9, 0.06), "steel", Role.TANK, EXACT)
	kit.box(Vector3(-0.1, 0.55, 0.57), Vector3(1.0, 0.36, 0.06), "nboard", Role.TANK, EXACT)
	kit.pop()
	for side: float in [-1.0, 1.0]:
		for i in 6:
			kit.box(Vector3(-2.3 + i * 1.04, 1.75, side * 1.6), Vector3(0.08, 0.9, 0.08), "steel", Role.METAL, EXACT)
	kit.box(Vector3(0.3, 2.2, -1.6), Vector3(5.3, 0.08, 0.08), "steel", Role.METAL, EXACT)
	kit.box(Vector3(-1.2, 2.2, 1.6), Vector3(2.3, 0.08, 0.08), "steel", Role.METAL, EXACT)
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

# Caught in the queue out on the night the water came. Everyone got off and walked
static func _bus(kit: NightKit) -> void:
	const ALONG := 0.145
	kit.push(BUS.x, 1.1, BUS.y, ALONG)
	for left: Array in [[-13.5, 0.4, 0.05, "cloth4", true], [-19.8, 0.2, -0.04, "cloth3", false], [10.8, 0.1, -0.03, "sheet1", true], [17.2, 0.7, 0.12, "cloth1", false],
			[-9.5, 6.6, 0.06, "cloth2", true], [-2.6, 7.0, -0.05, "tank2", false], [5.4, 6.7, 0.3, "cloth3", true], [13.4, 7.1, 0.0, "cloth5", false]]:
		DrownedStreet.car(kit, Vector3(left[0], 0, left[1]), left[2], left[3], left[4])
	kit.push(0, 0, 0, 0.03, 0.0, 0.03)
	kit.box(Vector3(0, 1.0, 0), Vector3(12.0, 1.3, 2.9), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 1.7, 0), Vector3(12.06, 0.14, 2.96), "cloth1", Role.TANK, EXACT)
	kit.box(Vector3(-0.1, 2.4, 0), Vector3(11.5, 1.4, 2.7), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(0, 3.35, 0), Vector3(11.9, 0.7, 2.86), "cloth1", Role.TANK, EXACT)
	kit.box(Vector3(0, 3.78, 0), Vector3(11.2, 0.2, 2.4), "cloth3", Role.TANK, EXACT)
	kit.box(Vector3(2.5, 4.0, 0), Vector3(2.0, 0.35, 1.5), "steel", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var x := -4.9 + i * 1.5
			if i == 5:
				kit.box(Vector3(x, 1.8, side * 1.44), Vector3(1.2, 2.5, 0.08), "nboard", Role.TANK, EXACT)
				for leaf: float in [-0.62, 0.62]:
					kit.box(Vector3(x + leaf, 1.8, side * 1.7), Vector3(0.08, 2.4, 0.55), "cloth3", Role.TANK, EXACT)
				continue
			kit.box(Vector3(x, 2.4, side * 1.36), Vector3(1.25, 1.1, 0.05), "glass", Role.GLASS, EXACT)
		for x: float in [-3.9, 4.0]:
			kit.tube(Vector3(x, 0.5, side * 1.25), Vector3(x, 0.5, side * 1.52), 0.62, 0.62, "rubber", Role.TANK, {"sides": 14, "exact": true})
			kit.tube(Vector3(x, 0.5, side * 1.5), Vector3(x, 0.5, side * 1.56), 0.26, 0.26, "steel", Role.TANK, {"sides": 10, "exact": true})
		kit.push(0, 0, 0, 0.0 if side > 0.0 else PI)
		_blind(kit, "8 HARBOUR", Vector3(side * 1.6, 3.35, 1.46), 0.36)
		kit.pop()
	for end: float in [-1.0, 1.0]:
		kit.box(Vector3(end * 5.72, 2.4, 0), Vector3(0.08, 1.1, 2.2), "glass", Role.GLASS, EXACT)
		kit.push(0, 0, 0, end * PI / 2.0)
		_blind(kit, "8", Vector3(0, 3.35, 5.98), 0.46)
		kit.pop()
		for z: float in [-1.1, 1.1]:
			kit.ball(Vector3(end * 6.03, 1.1, z), Vector3.ONE * 0.2, "namber", Role.NEON, {"sides": 8, "random": FLICKERS})
	kit.pop()
	kit.pop()

# Where it was going
static func _blind(kit: NightKit, text: String, at: Vector3, high: float) -> void:
	var wide := text.length() * high * 0.86
	kit.box(at, Vector3(wide + 0.3, high + 0.22, 0.1), "nboard", Role.TANK, EXACT)
	kit.neon_text(text, at + Vector3(-wide / 2.0 + high * 0.08, -high / 2.0, 0.09), high, "namber", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.03, "failing": [text.length() - 1] if text.length() > 1 else []})
