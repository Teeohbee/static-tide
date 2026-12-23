class_name WardShop
extends RefCounted
# Inside Auntie Rui's: a counter with a pot on the go, jars on the shelves, a fish tank, a bait fridge, rods by the
# door and her cat asleep on the counter. It hangs in the sky far behind the ward, so the camera sees only the room.
# Room frame: x across, z from the counter (-z) to the door (+z). The wall with the door in it isn't built: the camera
# looks in from there, like a stage set.

const Role := WardPalette.Role
const EXACT := {"exact": true}
const ORIGIN := Vector3(0, 60, 160)
const HALF := Vector2(4.5, 3.5)
const HEIGHT := 3.2
const DOOR := Vector3(0, 0, 2.9)
const RUI_SPOT := Vector3(0.9, 0, -2.55)
const REGULAR := Vector3(-2.1, 0, -1.05)
const COUNTER_Z := -1.9
const CAMERA := Vector3(0.0, 3.0, 6.2)
const LANTERN := Vector3(0, 2.5, -0.6)
const STOOLS := [-2.1, -0.6, 0.4, 1.5]
const JARS := ["njade", "namber", "nsalv", "npink"]

static func at(local: Vector3) -> Vector3:
	return ORIGIN + local

# Where you can walk in it
static func floor_map() -> WalkMap:
	var map := WalkMap.new(ORIGIN.y)
	map.add_area(_rect(-4.15, 4.15, -1.35, 3.25))
	map.add_block(_rect(-3.95, 3.35, COUNTER_Z - 0.45, COUNTER_Z + 0.45))
	map.add_block(_rect(-HALF.x, -HALF.x + 0.75, 0.05, 1.95))
	map.add_block(_rect(HALF.x - 0.8, HALF.x, -0.3, 0.9))
	map.add_block(_rect(HALF.x - 0.45, HALF.x, 1.8, 2.9))
	map.add_circle(Vector2(ORIGIN.x + REGULAR.x, ORIGIN.z + REGULAR.z), 0.45)
	for x: float in STOOLS:
		if x != REGULAR.x:
			map.add_circle(Vector2(ORIGIN.x + x, ORIGIN.z + COUNTER_Z + 0.85), 0.22)
	return map

static func _rect(x0: float, x1: float, z0: float, z1: float) -> Rect2:
	return Rect2(ORIGIN.x + x0, ORIGIN.z + z0, x1 - x0, z1 - z0)

static func build(b: WardKit) -> void:
	_shell(b)
	_counter(b)
	_shelves(b)
	_along_the_walls(b)
	_lanterns(b)

static func _shell(b: WardKit) -> void:
	var w := HALF.x * 2.0
	for i in 18:
		b.box(Vector3(-HALF.x + 0.25 + i * 0.5, -0.06, 1.6), Vector3(0.48, 0.12, 10.4), "wood" if i % 2 else "wood2", Role.WOOD, EXACT)
	b.box(Vector3(0, HEIGHT / 2.0, -HALF.y - 0.1), Vector3(w + 0.4, HEIGHT, 0.2), "sheet1", Role.WALL, EXACT)
	b.box(Vector3(0, 0.5, -HALF.y + 0.03), Vector3(w, 1.0, 0.06), "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * (HALF.x + 0.1), HEIGHT / 2.0, 0.6), Vector3(0.2, HEIGHT, 8.4), "sheet1", Role.WALL, EXACT)
		b.box(Vector3(side * (HALF.x - 0.02), 0.5, 0), Vector3(0.06, 1.0, 7.0), "wood2", Role.WOOD, EXACT)
		b.box(Vector3(side * (HALF.x - 0.05), 1.03, 0), Vector3(0.12, 0.08, 7.0), "frame", Role.WOOD, EXACT)
		b.box(Vector3(side * (HALF.x + 0.1), HEIGHT / 2.0, 6.4), Vector3(0.2, HEIGHT, 3.2), "nboard", Role.WALL, EXACT)
	b.box(Vector3(0, HEIGHT + 0.1, 0), Vector3(w + 0.4, 0.2, 7.4), "wallC", Role.WALL, EXACT)
	b.box(Vector3(0, HEIGHT + 0.1, 5.8), Vector3(w + 0.4, 0.2, 4.4), "nboard", Role.WALL, EXACT)
	b.box(Vector3(0, HEIGHT / 2.0, 8.0), Vector3(w + 0.4, HEIGHT + 0.6, 0.2), "nboard", Role.WALL, EXACT)
	for z: float in [-2.4, -0.6, 1.2, 3.0]:
		b.box(Vector3(0, HEIGHT - 0.1, z), Vector3(w, 0.18, 0.16), "wood2", Role.WOOD)
	b.box(Vector3(0, 0.02, 2.95), Vector3(1.5, 0.05, 0.85), "cloth2", Role.CLOTH)

static func _counter(b: WardKit) -> void:
	const Z := COUNTER_Z
	b.box(Vector3(-0.3, 0.5, Z), Vector3(7.0, 1.0, 0.75), "sheet2", Role.WOOD, EXACT)
	for i in 8:
		b.box(Vector3(-3.4 + i * 0.89, 0.5, Z + 0.39), Vector3(0.07, 0.95, 0.05), "wood2", Role.WOOD)
	b.box(Vector3(-0.3, 1.03, Z), Vector3(7.2, 0.08, 0.95), "frame", Role.WOOD, EXACT)
	b.pillar(Vector3(2.2, 1.07, Z - 0.05), 0.38, 0.36, 0.48, "steel", Role.METAL, {"sides": 12})
	b.pillar(Vector3(2.2, 1.5, Z - 0.05), 0.33, 0.33, 0.06, "tarp2", Role.TANK, {"sides": 12})
	for x: float in [-2.1, -0.6, 0.4]:
		b.pillar(Vector3(x, 1.07, Z + 0.15), 0.1, 0.18, 0.12, "cloth1", Role.TANK, {"sides": 10})
		b.tube(Vector3(x + 0.1, 1.2, Z), Vector3(x + 0.16, 1.21, Z + 0.32), 0.012, 0.012, "wood2", Role.WOOD)
	b.box(Vector3(-3.2, 1.24, Z - 0.05), Vector3(0.48, 0.34, 0.38), "tank", Role.TANK)
	b.box(Vector3(-3.2, 1.32, Z + 0.16), Vector3(0.32, 0.1, 0.04), "njade", Role.LAMP, EXACT)
	b.push(-1.35, 1.07, Z - 0.05)
	b.ball(Vector3(0, 0.12, 0), Vector3(0.28, 0.15, 0.2), "nboard", Role.TANK, {"sides": 8})
	b.ball(Vector3(0.22, 0.12, 0.1), Vector3(0.12, 0.11, 0.12), "nboard", Role.TANK, {"sides": 7})
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.24 + side * 0.07, 0.24, 0.1), Vector3(0.05, 0.09, 0.05), "nboard", Role.TANK, {"exact": true, "turn_z": -side * 0.3})
	b.tube(Vector3(-0.2, 0.05, 0.12), Vector3(0.2, 0.05, 0.22), 0.04, 0.03, "nboard", Role.TANK)
	b.pop()
	for x: float in STOOLS:
		b.pillar(Vector3(x, 0, Z + 0.85), 0.05, 0.05, 0.42, "steel", Role.METAL, {"sides": 6})
		b.pillar(Vector3(x, 0.4, Z + 0.85), 0.21, 0.21, 0.08, "cloth4", Role.CLOTH, {"sides": 10})

static func _shelves(b: WardKit) -> void:
	const Z := -HALF.y + 0.25
	for row in 3:
		var y := 1.4 + row * 0.48
		b.box(Vector3(-0.4, y, Z), Vector3(5.6, 0.06, 0.36), "wood", Role.WOOD, EXACT)
		for k in 9:
			b.pillar(Vector3(-3.0 + k * 0.62, y + 0.03, Z), 0.1, 0.1, 0.2, JARS[(k + row) % 4], Role.LAMP if (k + row) % 3 == 0 else Role.TANK, {"sides": 8})
			b.pillar(Vector3(-3.0 + k * 0.62, y + 0.23, Z), 0.08, 0.08, 0.05, "frame", Role.METAL, {"sides": 8})
	b.box(Vector3(-0.4, 2.88, Z + 0.02), Vector3(4.9, 0.44, 0.06), "nboard", Role.WOOD, EXACT)
	b.neon_text("BAIT", Vector3(-2.6, 2.74, Z + 0.09), 0.3, "namber", {"comes_on": 0.02, "gap": 0.95})
	b.neon_text("NOODLES", Vector3(-0.5, 2.74, Z + 0.09), 0.3, "nred", {"comes_on": 0.02, "gap": 0.95})

static func _along_the_walls(b: WardKit) -> void:
	const TANK_X := -HALF.x + 0.4
	b.box(Vector3(TANK_X, 0.4, 1.0), Vector3(0.62, 0.8, 1.85), "wood", Role.WOOD)
	b.box(Vector3(TANK_X, 1.18, 1.0), Vector3(0.5, 0.75, 1.7), "tarp1", Role.TANK, EXACT)
	b.box(Vector3(TANK_X, 1.58, 1.0), Vector3(0.56, 0.08, 1.78), "frame", Role.WOOD, EXACT)
	for i in 3:
		b.ball(Vector3(TANK_X + 0.26, 1.0 + i * 0.18, 0.5 + i * 0.4), Vector3(0.03, 0.07, 0.14), "namber", Role.LAMP, {"sides": 6})
		b.tube(Vector3(TANK_X + 0.26, 0.82, 0.4 + i * 0.55), Vector3(TANK_X + 0.26, 1.2, 0.45 + i * 0.55), 0.03, 0.012, "leaf2", Role.LEAF)
	const FRIDGE_X := HALF.x - 0.4
	b.box(Vector3(FRIDGE_X, 0.95, 0.3), Vector3(0.75, 1.9, 1.1), "tank2", Role.TANK, EXACT)
	b.box(Vector3(FRIDGE_X - 0.39, 1.05, 0.3), Vector3(0.05, 1.5, 0.9), "nsalv", Role.LAMP, EXACT)
	for i in 3:
		b.box(Vector3(FRIDGE_X - 0.42, 0.65 + i * 0.42, 0.3), Vector3(0.04, 0.05, 0.9), "steel", Role.METAL, EXACT)
	for i in 4:
		var foot := Vector3(HALF.x - 0.35, 0, 2.0 + i * 0.22)
		b.tube(foot, foot + Vector3(0.28, 2.4, 0), 0.025, 0.012, "wood2" if i % 2 else "funnel", Role.WOOD)
	# Mei's photograph, and a candle under it
	b.box(Vector3(-HALF.x + 0.04, 1.8, -0.8), Vector3(0.05, 0.5, 0.4), "funnel", Role.WOOD, EXACT)
	b.box(Vector3(-HALF.x + 0.08, 1.8, -0.8), Vector3(0.03, 0.38, 0.28), "glass", Role.TANK, EXACT)
	b.box(Vector3(-HALF.x + 0.12, 1.4, -0.8), Vector3(0.2, 0.04, 0.36), "wood2", Role.WOOD)
	b.lamp(Vector3(-HALF.x + 0.14, 1.48, -0.8), 0.05, "lamp", 0.2)
	b.box(Vector3(HALF.x - 0.02, 1.8, -1.3), Vector3(0.04, 0.85, 0.6), "cloth1", Role.CLOTH, EXACT)
	b.box(Vector3(-HALF.x + 0.03, 1.8, 2.6), Vector3(0.04, 0.85, 0.6), "tarp2", Role.CLOTH, EXACT)
	b.pot(Vector3(-3.9, 0, 3.0), 0.8, 4)
	b.pot(Vector3(3.8, 0, -1.0), 0.7, 9)

static func _lanterns(b: WardKit) -> void:
	for x: float in [-2.6, 0.0, 2.6]:
		b.tube(Vector3(x, HEIGHT, -0.6), Vector3(x, HEIGHT - 0.4, -0.6), 0.015, 0.015, "cable", Role.CABLE)
		b.ball(Vector3(x, HEIGHT - 0.68, -0.6), Vector3(0.25, 0.3, 0.25), "nred", Role.LAMP, {"sides": 10})
		for y: float in [-0.4, -0.96]:
			b.pillar(Vector3(x, HEIGHT + y - 0.03, -0.6), 0.12, 0.12, 0.06, "nboard", Role.WOOD, {"sides": 10})
