class_name NightLandmarks
extends RefCounted
# The few lights out over the drowned ward worth steering for. Drawn into NightKit; what they light is in night_lights.gdshaderinc

const Role := WardPalette.Role
const EXACT := {"exact": true}
const FROM_DUSK := 0.05
const FLICKERS := 0.806  # Where the neon shader looks for a failing tube
const MACHINE := Vector2(-120.2, 47.7)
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

static func _light(kit: NightKit, at: Vector3, size: Vector3, paint: String, fails := false) -> void:
	kit.box(at, size, paint, Role.NEON, {"exact": true, "random": FLICKERS if fails else FROM_DUSK})

# Still plugged into something, on a roof just under the water
static func _machine(kit: NightKit) -> void:
	kit.push(MACHINE.x, -1.2, MACHINE.y, 0.75, 0.0, 0.05)
	kit.box(Vector3(0, 0.3, 0), Vector3(3.0, 0.6, 2.4), "slab")
	kit.box(Vector3(0, 2.5, 0), Vector3(1.9, 3.8, 1.3), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 4.5, 0.05), Vector3(2.1, 0.22, 1.6), "cloth1", Role.TANK, EXACT)
	_light(kit, Vector3(-0.2, 3.1, 0.66), Vector3(1.3, 1.7, 0.06), "bfeee6")
	for row in 3:
		for i in 4:
			kit.pillar(Vector3(-0.68 + i * 0.32, 2.42 + row * 0.52, 0.74), 0.1, 0.1, 0.34, ["nred", "sheet1", "namber", "cloth3"][(i + row) % 4], Role.TANK, {"sides": 7, "exact": true})
	_light(kit, Vector3(0, 4.15, 0.68), Vector3(1.7, 0.3, 0.06), "nred", true)
	_light(kit, Vector3(0.72, 3.0, 0.68), Vector3(0.16, 0.7, 0.05), "njade")
	kit.box(Vector3(0, 1.4, 0.68), Vector3(1.3, 0.4, 0.06), "nboard", Role.TANK, EXACT)
	kit.pop()

# Shop signs still lit on roofs under the way out. They lie back, to be read from above on the way west
static func _street(kit: NightKit) -> void:
	for sign_of: Array in [["NOODLES", -142.0, 57.0, 2.6, "npink", 0.12], ["KARAOKE", -163.0, 74.0, 2.4, "njade", -0.08], ["BATHS", -169.0, 55.0, 3.0, "namber", 0.05], ["HOTEL", -186.0, 68.0, 3.0, "nred", -0.12]]:
		var text: String = sign_of[0]
		var high: float = sign_of[3]
		var wide := text.length() * high * 0.86
		kit.push(sign_of[1], -2.1, sign_of[2], PI / 2.0 + float(sign_of[5]), -PI / 2.0 + 0.2)
		kit.box(Vector3(0, 0, -0.3), Vector3(wide + 1.0, high + 1.2, 0.2), "nboard", Role.TANK, EXACT)
		kit.neon_text(text, Vector3(-wide / 2.0 + high * 0.36, -high / 2.0, 0), high, sign_of[4], {"comes_on": FROM_DUSK, "slick": true, "radius": 0.13, "failing": [1]})
		kit.pop()

# The last one home. Its hazard lights and a few windows are still going
static func _bus(kit: NightKit) -> void:
	kit.push(BUS.x, 1.1, BUS.y, PI + 0.3, 0.0, 0.03)
	kit.box(Vector3(0, 1.0, 0), Vector3(12.0, 1.5, 2.9), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 2.45, 0), Vector3(11.8, 1.5, 2.7), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(0, 3.35, 0), Vector3(12.0, 0.4, 2.9), "cloth1", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			if i != 1:
				_light(kit, Vector3(-4.8 + i * 1.75, 2.45, side * 1.38), Vector3(1.45, 1.1, 0.06), "ncream", i in [2, 5])
		for x: float in [-3.9, 3.7]:
			kit.tube(Vector3(x, 0.45, side * 1.2), Vector3(x, 0.45, side * 1.5), 0.55, 0.55, "rubber", Role.TANK, {"sides": 12, "exact": true})
	for x: float in [-6.03, 6.03]:
		for z: float in [-1.1, 1.1]:
			kit.ball(Vector3(x, 1.1, z), Vector3.ONE * 0.24, "namber", Role.NEON, {"sides": 8, "random": FLICKERS})
	kit.box(Vector3(0, 4.0, 1.3), Vector3(6.4, 1.1, 0.15), "nboard", Role.TANK, EXACT)
	kit.neon_text("LAST BUS", Vector3(-2.7, 3.65, 1.45), 0.75, "namber", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.06})
	kit.pop()

# Somebody never left
static func _house(kit: NightKit) -> void:
	const TOP := 2.2
	kit.push(HOUSE.x, TOP, HOUSE.y, PI - 0.17)
	kit.box(Vector3(0, 1.4, 0), Vector3(5.4, 2.8, 3.6), "wallA", Role.WALL, EXACT)
	kit.box(Vector3(0, 2.95, 0.2), Vector3(6.2, 0.2, 4.6), "rust", Role.SHEET, {"turn_x": 0.08, "exact": true})
	for at: Vector3 in [Vector3(-1.4, 1.5, 1.82), Vector3(-1.4, 1.5, -1.82), Vector3(1.4, 1.5, -1.82)]:
		_light(kit, at, Vector3(1.3, 1.1, 0.06), "ffb85c")
		for bar: Vector3 in [Vector3(0.07, 1.2, 0.12), Vector3(1.4, 0.07, 0.12)]:
			kit.box(at, bar, "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		_light(kit, Vector3(side * 2.72, 1.5, 0.2), Vector3(0.06, 1.0, 1.2), "ffb85c")
	kit.box(Vector3(1.3, 1.1, 1.83), Vector3(1.0, 2.1, 0.08), "sheet1", Role.WOOD, EXACT)
	kit.pillar(Vector3(2.1, 2.9, -1.0), 0.12, 0.12, 1.3, "rust")
	kit.pop()
	var pole := Vector3(HOUSE.x + 3.5, TOP, HOUSE.y - 1.0)
	kit.pillar(pole, 0.09, 0.07, 5.0, "wood2", Role.WOOD)
	for far: Vector3 in [Vector3(-377.8, 4.7, 106.7), Vector3(-380.3, 4.9, 113.4), Vector3(-403.8, 4.6, 100.8), Vector3(-366.5, 4.6, 107.6)]:
		_bulbs(kit, pole + Vector3(0, 4.8, 0), far)
		kit.pillar(Vector3(far.x, 1.5, far.z), 0.08, 0.06, far.y - 1.4, "wood2", Role.WOOD)

static func _bulbs(kit: NightKit, a: Vector3, b: Vector3) -> void:
	const SAG := 0.9
	kit.cable(a, b, SAG)
	var count := int(a.distance_to(b) / 1.5)
	for i in range(1, count):
		kit.ball(WardMesher.along_cable(a, b, SAG, float(i) / count) - Vector3(0, 0.14, 0), Vector3.ONE * 0.13, ["namber", "ncream", "namber", "nred"][i % 4], Role.NEON, {"sides": 6, "random": FROM_DUSK})
