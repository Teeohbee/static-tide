class_name WardMore
extends RefCounted
# What the ward needs to be walked and sailed that the reference, seen from one place, never had: the towers' other
# sides, a deck under the lookout's rail, doorsteps, the raft's float, what marks each fishing spot, Rui's shop and
# the buoys at the edge of the map

const Role := WardPalette.Role
const EXACT := {"exact": true}
const LOOKOUT_Y := 3.35
# Tower, metres along its front, half width, floor
const DOORSTEPS := [[0, 4.5, 0.6, 2.0], [0, 7.2, 1.0, 8.1], [0, 13.3, 0.9, 14.1], [1, 1.5, 0.6, 5.0], [1, 10.5, 0.6, 5.0], [1, 12.9, 1.1, 8.0],
	[1, 4.5, 0.8, 14.1]]
const LIMIT_BUOYS := 13.0

static func build(b: WardKit) -> void:
	_other_sides(b)
	_doorsteps(b)
	_lookout(b)
	_raft_float(b)
	_limit(b)

# --- The towers' other sides ---

static func _other_sides(b: WardKit) -> void:
	WardPlan.push_tower_a(b)
	_side(b, "tower_a_north", Vector3(15, 0, 0), PI / 2.0, 13, 7, 311)
	_side(b, "tower_a_back", Vector3(15, 0, -13), PI, 15, 7, 317)
	b.pop()
	WardPlan.push_tower_b(b)
	_side(b, "tower_b_north", Vector3(0, 0, -13), -PI / 2.0, 13, 4, 331)
	_side(b, "tower_b_back", Vector3(15, 0, -13), PI, 15, 4, 337)
	b.pop()
	WardPlan.push_tower_c(b)
	_side(b, "tower_c_west", Vector3(0, 0, -12), -PI / 2.0, 12, 8, 347)
	_side(b, "tower_c_east", Vector3(14, 0, 0), PI / 2.0, 12, 8, 349)
	_side(b, "tower_c_back", Vector3(14, 0, -12), PI, 14, 8, 353)
	b.pop()

static func _side(b: WardKit, part: String, at: Vector3, turn: float, width: float, highest: int, seed_value: int) -> void:
	b.push(at.x, at.y, at.z, turn)
	b.begin_part(part)
	b.facade(width, -1, highest, seed_value, {}, {"glow": 0.34})
	b.end_part()
	b.pop()

# --- Where people walk ---

static func _doorsteps(b: WardKit) -> void:
	b.begin_part("doorsteps")
	for step: Array in DOORSTEPS:
		if step[0] == 0:
			WardPlan.push_tower_a(b)
		else:
			WardPlan.push_tower_b(b)
		for i in 5:
			b.box(Vector3(float(step[1]), float(step[3]) - 0.06, 0.24 + i * 0.27), Vector3(float(step[2]) * 2.0, 0.08, 0.24), "wood" if i % 2 else "wood2", Role.WOOD)
		for side: float in [-0.7, 0.7]:
			b.tube(Vector3(step[1] + side * step[2], step[3] - 0.7, 0.05), Vector3(step[1] + side * step[2], step[3] - 0.1, 1.2), 0.04, 0.04, "rust")
		b.pop()
	b.end_part()

# A stage on piles behind the rail the reference looks out over, with steps down to a float
static func _lookout(b: WardKit) -> void:
	b.begin_part("lookout")
	for i in 12:
		b.box(Vector3(-2.75 + i * 0.5, LOOKOUT_Y - 0.05, 21.4), Vector3(0.45, 0.1, 3.5 + (b.rng.next() - 0.5) * 0.15), "wood" if b.rng.next() < 0.5 else "wood2", Role.WOOD)
	for z: float in [20.1, 22.7]:
		b.box(Vector3(0, LOOKOUT_Y - 0.2, z), Vector3(6, 0.18, 0.16), "wood2", Role.WOOD)
		for x: float in [-2.8, 0.0, 2.8]:
			b.pillar(Vector3(x, -7, z), 0.14, 0.13, 10.2, "wood2", Role.WOOD)
	for x: float in [-3.0, 3.0]:
		_rail(b, Vector3(x, LOOKOUT_Y, 19.7), Vector3(x, LOOKOUT_Y, 23.1))
	_rail(b, Vector3(-3, LOOKOUT_Y, 23.1), Vector3(1.55, LOOKOUT_Y, 23.1))
	b.box(Vector3(-2.2, LOOKOUT_Y + 0.3, 22.6), Vector3(1.2, 0.5, 0.45), "sheet2", Role.WOOD)
	b.pot(Vector3(2.5, LOOKOUT_Y, 20.2), 0.8, 12)
	b.pot(Vector3(-2.5, LOOKOUT_Y, 20.2), 0.7, 15)
	b.pillar(Vector3(-3, LOOKOUT_Y, 23.1), 0.06, 0.05, 2.5, "wood2", Role.WOOD)
	b.lamp(Vector3(-3, LOOKOUT_Y + 2.6, 23.1), 0.15, "lamp", 1.4)
	for i in 9:
		var t := (i + 0.5) / 9.0
		b.box(Vector3(2.2, lerpf(LOOKOUT_Y - 0.05, 0.5, t), lerpf(23.1, 25.0, t)), Vector3(1.05, 0.07, 0.3), "wood", Role.WOOD)
	for side: float in [1.65, 2.75]:
		b.tube(Vector3(side, LOOKOUT_Y - 0.15, 23.1), Vector3(side, 0.4, 25.0), 0.06, 0.06, "wood2", Role.WOOD)
		b.tube(Vector3(side, LOOKOUT_Y + 0.95, 23.1), Vector3(side, 1.45, 25.0), 0.035, 0.035, "steel")
	for i in 11:
		b.box(Vector3(-2.75 + i * 0.55, 0.44, 25.0), Vector3(0.5, 0.1, 1.7), "wood" if i % 3 else "wood2", Role.WOOD)
	for i in 4:
		b.tube(Vector3(-2.4 + i * 1.6, 0.02, 24.3), Vector3(-2.4 + i * 1.6, 0.02, 25.7), 0.32, 0.32, "tank" if i % 2 else "rust", Role.TANK, {"sides": 9})
	for x: float in [-2.7, 0.9]:
		b.pillar(Vector3(x, -7, 24.15), 0.12, 0.11, 8.6, "wood2", Role.WOOD)
	b.end_part()

static func _rail(b: WardKit, from: Vector3, to: Vector3) -> void:
	const UP := Vector3(0, 1.02, 0)
	b.tube(from + UP, to + UP, 0.04, 0.04, "wood", Role.WOOD)
	b.tube(from + UP * 0.5, to + UP * 0.5, 0.025, 0.025, "steel")
	var posts := maxi(1, roundi(from.distance_to(to) / 1.5))
	for i in posts + 1:
		var at := from.lerp(to, float(i) / posts)
		b.tube(at, at + UP, 0.035, 0.035, "wood2", Role.WOOD)

static func _raft_float(b: WardKit) -> void:
	b.push(-0.24, 0, -20.9, 0.3)
	b.begin_part("raft_float")
	for i in 4:
		b.box(Vector3(-0.78 + i * 0.52, 0.34, 0), Vector3(0.48, 0.1, 2.4), "wood" if i % 2 else "wood2", Role.WOOD)
	for z: float in [-0.8, 0.8]:
		b.tube(Vector3(-0.95, 0.05, z), Vector3(0.95, 0.05, z), 0.28, 0.28, "tank2" if z < 0.0 else "tank", Role.TANK, {"sides": 9})
	b.pillar(Vector3(0.9, -5, -1.25), 0.1, 0.09, 7.0, "wood2", Role.WOOD)
	b.lamp(Vector3(0.9, 2.15, -1.25), 0.13, "lamp", 1.0)
	b.end_part()
	b.pop()

# Buoys round the edge of the map, red one side and green the other
static func _limit(b: WardKit) -> void:
	var r := WardPlaces.LIMIT.grow(1.6)
	b.begin_part("limit")
	for side in 4:
		var from: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][side]
		var to: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][side]
		var count := roundi(from.distance_to(to) / LIMIT_BUOYS)
		for i in count:
			var p := from.lerp(to, float(i) / count)
			WardSigns.channel_buoy(b, Vector3(p.x, 0, p.y), "nred" if side in [0, 1] else "njade")
	b.end_part()

# --- What marks each fishing spot, about its foot at the waterline ---

static func mark(b: WardKit, spot: String) -> void:
	match spot:
		"canal": _stone_lantern(b)
		"market": _net_floats(b)
		"drain": _outfall(b)
		"arcade": _cabinet(b)
		"floodgate": _tide_gauge(b)
		"estuary": _light_buoy(b)

static func _stone_lantern(b: WardKit) -> void:
	b.pillar(Vector3(0, -4, 0), 0.42, 0.36, 4.5, "slab", Role.WALL, {"sides": 8})
	b.pillar(Vector3(0, 0.5, 0), 0.22, 0.18, 1.0, "tarp3", Role.WALL, {"sides": 8})
	b.box(Vector3(0, 1.58, 0), Vector3(0.8, 0.16, 0.8), "slab")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.box(Vector3(corner.x * 0.28, 1.95, corner.y * 0.28), Vector3(0.1, 0.6, 0.1), "tarp3")
	b.lamp(Vector3(0, 1.95, 0), 0.22, "namber", 1.6)
	b.pillar(Vector3(0, 2.25, 0), 0.75, 0.12, 0.42, "sheet2", Role.SHEET, {"sides": 4})
	b.ball(Vector3(0, 2.78, 0), Vector3.ONE * 0.12, "funnel", Role.METAL, {"sides": 6})
	b.cable(Vector3(-0.42, 1.5, 0.42), Vector3(0.42, 1.5, 0.42), 0.12, 0.03, "rope", 6)
	for x: float in [-0.2, 0.2]:
		b.cloth(Vector3(x, 1.4, 0.43), 0.16, 0.34, "cloth1", {"sway": 0.6})

static func _net_floats(b: WardKit) -> void:
	b.pillar(Vector3(0, -6, 0), 0.17, 0.15, 9.6, "wood2", Role.WOOD)
	b.pillar(Vector3(1.5, -6, 0.3), 0.14, 0.13, 7.6, "wood", Role.WOOD)
	b.cable(Vector3(0, 3.2, 0), Vector3(1.5, 1.5, 0.3), 0.3, 0.03, "rope", 9)
	for i in range(1, 7):
		var at := WardMesher.along_cable(Vector3(0, 3.2, 0), Vector3(1.5, 1.5, 0.3), 0.3, i / 7.0)
		b.ball(at - Vector3(0, 0.2, 0), Vector3.ONE * 0.18, ["sheet3", "cloth1", "sheet2"][i % 3], Role.TANK, {"sides": 7})
	b.box(Vector3(-0.1, 2.2, 0.22), Vector3(1.0, 0.7, 0.08), "nboard", Role.WOOD)
	b.neon([Vector3(-0.45, 2.2, 0.3), Vector3(-0.2, 2.4, 0.3), Vector3(0.12, 2.2, 0.3), Vector3(0.3, 2.38, 0.3), Vector3(0.3, 2.02, 0.3),
		Vector3(0.12, 2.2, 0.3), Vector3(-0.2, 2.0, 0.3), Vector3(-0.45, 2.2, 0.3)], 0.035, "npink", 0.04)
	b.lamp(Vector3(0, 3.8, 0), 0.2, "njade", 1.4)

static func _outfall(b: WardKit) -> void:
	for x: float in [-1.1, 1.1]:
		b.box(Vector3(x, 0.2, 0), Vector3(0.28, 5.0, 0.28), "rust", Role.METAL)
	b.box(Vector3(0, 2.75, 0), Vector3(2.7, 0.4, 0.5), "sheet3", Role.METAL)
	for i in 8:
		b.tube(Vector3(-0.85 + i * 0.245, -1.5, 0), Vector3(-0.85 + i * 0.245, 2.5, 0), 0.05, 0.05, "steel")
	b.box(Vector3(0.3, 0.12, 0.45), Vector3(1.1, 0.16, 0.3), "wood", Role.WOOD, {"turn_y": 0.4})
	b.ball(Vector3(-0.5, 0.05, 0.5), Vector3(0.2, 0.16, 0.2), "cloth2", Role.TANK, {"sides": 6})
	b.pillar(Vector3(1.1, 2.9, 0), 0.06, 0.05, 1.2, "steel")
	b.lamp(Vector3(1.1, 4.2, 0), 0.2, "namber", 1.5)

static func _cabinet(b: WardKit) -> void:
	b.push(0, -0.4, 0, 2.5, 0.12, 0.1)
	b.box(Vector3(0, 1.0, 0), Vector3(1.5, 3.4, 1.1), "cabin2", Role.SHEET)
	b.box(Vector3(0, 1.75, 0.57), Vector3(1.2, 0.95, 0.06), "lit", Role.LIT, EXACT)
	b.box(Vector3(0, 1.05, 0.75), Vector3(1.45, 0.16, 0.55), "sheet2", Role.SHEET)
	b.box(Vector3(0, 2.95, 0.15), Vector3(1.7, 0.62, 1.3), "nboard", Role.WOOD)
	b.neon_text("PLAY", Vector3(-0.62, 2.8, 0.86), 0.36, "npink", {"slick": true, "comes_on": 0.03, "gap": 0.9})
	b.lamp(Vector3(0, 3.42, 0), 0.17, "njade", 1.2)
	b.pop()

static func _tide_gauge(b: WardKit) -> void:
	b.pillar(Vector3(0, -8, 0), 0.6, 0.5, 8.5, "slab", Role.WALL, {"sides": 8})
	for i in 9:
		b.box(Vector3(0, 0.8 + i * 0.55, 0), Vector3(0.5, 0.55, 0.5), "sheet2" if i % 2 else "tank2", Role.SHEET)
	for i in 4:
		b.box(Vector3(0, 1.4 + i, 0.3), Vector3(0.9, 0.1, 0.06), "steel", Role.METAL)
	b.box(Vector3(0, 5.6, 0), Vector3(1.5, 0.14, 1.5), "rust", Role.METAL)
	b.pillar(Vector3(0, 5.65, 0), 0.4, 0.36, 0.7, "cabin", Role.TANK, {"sides": 8})
	b.lamp(Vector3(0, 6.7, 0), 0.32, "nred", 2.0)
	b.pillar(Vector3(0, 6.95, 0), 0.5, 0.05, 0.35, "rust", Role.SHEET, {"sides": 8})
	b.ladder(Vector3(0, 0.2, -0.4), Vector3(0, 5.6, -0.4))

static func _light_buoy(b: WardKit) -> void:
	b.pillar(Vector3(0, -0.6, 0), 1.1, 1.0, 1.1, "hull", Role.TANK, {"sides": 12})
	b.pillar(Vector3(0, 0.5, 0), 1.12, 1.08, 0.14, "cabin", Role.TANK, {"sides": 12})
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		b.tube(Vector3(cos(a) * 0.8, 0.6, sin(a) * 0.8), Vector3(cos(a) * 0.3, 3.7, sin(a) * 0.3), 0.07, 0.07, "hull")
	b.ball(Vector3(0, 2.1, 0), Vector3(0.34, 0.4, 0.34), "funnel", Role.METAL, {"sides": 8})
	b.box(Vector3(0, 3.75, 0), Vector3(1.0, 0.1, 1.0), "rust", Role.METAL)
	b.lamp(Vector3(0, 4.15, 0), 0.34, "ncream", 2.2)
	b.pillar(Vector3(0, 4.45, 0), 0.5, 0.06, 0.3, "hull", Role.SHEET, {"sides": 8})
