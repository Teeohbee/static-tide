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
const TEMPLE := Vector2(-462.0, -64.0)
const BUS := Vector2(-201.0, 286.5)
const ROOFS := Vector2(LeftToRot.BAR.x, LeftToRot.BAR.z)
const ALL: Array[Vector2] = [MACHINE, STREET, TEMPLE, BUS, ROOFS]

# What still shines or stands under the water, so that no still water lies over it
static func sunken_ground() -> Array[PackedVector2Array]:
	return DrownedStreet.footprints() + ([DrownedStreet.road(), TempleTop.yard(TEMPLE)] as Array[PackedVector2Array])

static func draw(kit: NightKit) -> void:
	for sight: Array in [["machine", WaitingRoof.draw.bind(MACHINE, MACHINE_TURN)], ["street", DrownedStreet.draw], ["temple", TempleTop.draw.bind(TEMPLE)], ["bus", _bus], ["roofs", LeftToRot.bar]]:
		kit.begin_part("sight_" + sight[0])
		(sight[1] as Callable).call(kit)
		kit.end_part()

# A paper lantern on its cord, hung from `from`
static func paper_lantern(kit: NightKit, from: Vector3, drop: float, size: float) -> void:
	var middle := from - Vector3(0, drop, 0)
	kit.pillar(middle, 0.03, 0.03, drop, "nboard", Role.WOOD, EXACT)
	kit.ball(middle, Vector3(size, size * 1.2, size), "nred", Role.NEON, {"sides": 10, "random": FROM_DUSK})
	for end: float in [-1.15, 1.0]:
		kit.pillar(middle + Vector3(0, end * size, 0), size * 0.5, size * 0.5, size * 0.2, "nboard", Role.TANK, {"sides": 8, "exact": true})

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
