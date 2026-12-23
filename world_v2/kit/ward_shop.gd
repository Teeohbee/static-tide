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
const RUI_SPOT := Vector3(0.9, 0.26, -2.55)  # On the duckboard behind her counter
const REGULAR := Vector3(-2.1, 0, -1.05)
const COUNTER_Z := -1.9
const COUNTER_REACH := 0.53  # From its middle to the front of its padding
const CAMERA := Vector3(0.0, 3.0, 6.2)
const LANTERN := Vector3(0, 2.5, -0.6)
const STOOLS := [-2.1, -0.6, 0.4, 1.5]
const JARS := ["cloth4", "sheet1", "tank2", "cloth2"]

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
	_lino(b)
	b.box(Vector3(0, HEIGHT / 2.0, -HALF.y - 0.1), Vector3(w + 0.4, HEIGHT, 0.2), "wood", Role.WOOD, EXACT)
	for i in 22:
		b.box(Vector3(-HALF.x + 0.2 + i * 0.41, 2.1, -HALF.y + 0.015), Vector3(0.03, 2.2, 0.03), "wood2", Role.WOOD, EXACT)
	b.box(Vector3(0, 0.5, -HALF.y + 0.03), Vector3(w, 1.0, 0.06), "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * (HALF.x + 0.1), HEIGHT / 2.0, 0.6), Vector3(0.2, HEIGHT, 8.4), "sheet1", Role.WALL, EXACT)
		for i in 3:
			b.box(Vector3(side * (HALF.x - 0.012), 2.5 - i * 0.19, 0), Vector3(0.024, 0.175, 7.0), WardPeriod.STRIPES[i], Role.WOOD, EXACT)
		b.box(Vector3(side * (HALF.x - 0.02), 0.5, 0), Vector3(0.06, 1.0, 7.0), "wood2", Role.WOOD, EXACT)
		b.box(Vector3(side * (HALF.x - 0.05), 1.03, 0), Vector3(0.12, 0.08, 7.0), "frame", Role.WOOD, EXACT)
		b.box(Vector3(side * (HALF.x + 0.1), HEIGHT / 2.0, 6.4), Vector3(0.2, HEIGHT, 3.2), "nboard", Role.WALL, EXACT)
	b.box(Vector3(0, HEIGHT + 0.1, 0), Vector3(w + 0.4, 0.2, 7.4), "wallC", Role.WALL, EXACT)
	b.box(Vector3(0, HEIGHT + 0.1, 5.8), Vector3(w + 0.4, 0.2, 4.4), "wood", Role.WOOD, EXACT)
	b.box(Vector3(0, HEIGHT / 2.0, 8.0), Vector3(w + 0.4, HEIGHT + 0.6, 0.2), "nboard", Role.WALL, EXACT)
	for z: float in [-2.4, -0.6, 1.2, 3.0]:
		b.box(Vector3(0, HEIGHT - 0.1, z), Vector3(w, 0.18, 0.16), "wood2", Role.WOOD)
	b.box(Vector3(0, 0.02, 2.95), Vector3(1.5, 0.05, 0.85), "cloth2", Role.CLOTH)

# Brown and mustard squares, a cream dot in every other one
static func _lino(b: WardKit) -> void:
	const TILE := 0.9
	b.box(Vector3(0, -0.07, 1.6), Vector3(9.0, 0.12, 10.4), "wood2", Role.WOOD, EXACT)
	for i in 10:
		for k in 11:
			if (i + k) % 2:
				continue
			var middle := Vector3(-HALF.x + (i + 0.5) * TILE, -0.007, -HALF.y + (k + 0.5) * TILE)
			b.box(middle, Vector3(TILE, 0.012, TILE), "wood", Role.WOOD, EXACT)
			b.pillar(middle, TILE * 0.36, TILE * 0.36, 0.010, "cloth4", Role.WOOD, {"sides": 16, "exact": true})
			b.pillar(middle, TILE * 0.2, TILE * 0.2, 0.014, "cloth2", Role.WOOD, {"sides": 14, "exact": true})

static func _counter(b: WardKit) -> void:
	const Z := COUNTER_Z
	b.box(Vector3(-0.3, 0.5, Z), Vector3(6.3, 1.0, 0.75), "sheet2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		b.pillar(Vector3(-0.3 + side * 3.15, 0, Z), 0.375, 0.375, 1.0, "sheet2", Role.WOOD, {"sides": 18, "exact": true, "joined": true})
	b.box(Vector3(-0.3, 1.03, Z), Vector3(6.3, 0.08, 0.95), "frame", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		b.pillar(Vector3(-0.3 + side * 3.15, 0.99, Z), 0.475, 0.475, 0.08, "frame", Role.WOOD, {"sides": 18, "exact": true, "joined": true})
	for i in 15:
		b.pillar(Vector3(-3.24 + i * 0.42, 0.2, Z + COUNTER_REACH - 0.2), 0.2, 0.2, 0.68, "sheet2" if i % 2 else "tarp2", Role.CLOTH, {"sides": 12, "exact": true})
	b.tube(Vector3(-3.4, 0.16, Z + 0.5), Vector3(2.8, 0.16, Z + 0.5), 0.025, 0.025, "steel", Role.METAL)
	b.pillar(Vector3(2.2, 1.07, Z - 0.05), 0.38, 0.36, 0.48, "steel", Role.METAL, {"sides": 12})
	b.pillar(Vector3(2.2, 1.5, Z - 0.05), 0.33, 0.33, 0.06, "tarp2", Role.TANK, {"sides": 12})
	for x: float in [-2.1, -0.6, 0.4]:
		b.pillar(Vector3(x, 1.07, Z + 0.15), 0.1, 0.18, 0.12, "cloth1", Role.TANK, {"sides": 10})
		b.tube(Vector3(x + 0.1, 1.2, Z), Vector3(x + 0.16, 1.21, Z + 0.32), 0.012, 0.012, "wood2", Role.WOOD)
	WardPeriod.telly(b, Vector3(-3.15, 1.07, Z - 0.05), 0.5)
	WardPeriod.tin_stack(b, Vector3(2.98, 1.07, Z), 3, ["cloth2", "cloth4", "sheet1"])
	WardPeriod.bowls(b, Vector3(1.55, 1.07, Z - 0.15), 5)
	b.push(-1.35, 1.07, Z - 0.05)
	b.ball(Vector3(0, 0.12, 0), Vector3(0.28, 0.15, 0.2), "nboard", Role.TANK, {"sides": 8})
	b.ball(Vector3(0.22, 0.12, 0.1), Vector3(0.12, 0.11, 0.12), "nboard", Role.TANK, {"sides": 7})
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.24 + side * 0.07, 0.24, 0.1), Vector3(0.05, 0.09, 0.05), "nboard", Role.TANK, {"exact": true, "turn_z": -side * 0.3})
	b.tube(Vector3(-0.2, 0.05, 0.12), Vector3(0.2, 0.05, 0.22), 0.04, 0.03, "nboard", Role.TANK)
	b.pop()
	for x: float in STOOLS:
		b.pillar(Vector3(x, 0, Z + 0.85), 0.05, 0.05, 0.42, "steel", Role.METAL, {"sides": 6})
		b.pillar(Vector3(x, 0, Z + 0.85), 0.17, 0.13, 0.03, "steel", Role.METAL, {"sides": 14, "exact": true})
		b.pillar(Vector3(x, 0.39, Z + 0.85), 0.225, 0.225, 0.03, "steel", Role.METAL, {"sides": 16, "exact": true})
		b.pillar(Vector3(x, 0.42, Z + 0.85), 0.23, 0.2, 0.07, "cloth2", Role.CLOTH, {"sides": 16, "exact": true})

static func _shelves(b: WardKit) -> void:
	b.box(Vector3(RUI_SPOT.x, RUI_SPOT.y / 2.0, RUI_SPOT.z), Vector3(1.5, RUI_SPOT.y, 0.5), "wood2", Role.WOOD, EXACT)
	const Z := -HALF.y + 0.25
	for row in 2:
		var y := 1.4 + row * 0.44
		b.box(Vector3(-0.4, y, Z), Vector3(5.6, 0.05, 0.34), "wood2", Role.WOOD, EXACT)
		for k in 14:
			var x := -3.0 + k * 0.4
			if absf(x - RUI_SPOT.x) < 0.45:
				continue
			if (k + row) % 5 == 4:
				WardPeriod.tub(b, Vector3(x, y + 0.025, Z), 0.1, JARS[k % 4])
			else:
				WardPeriod.tin(b, Vector3(x, y + 0.025, Z), 0.085, 0.2, JARS[(k * 3 + row) % 4], "cloth1" if k % 2 else "tarp2")
	b.box(Vector3(-0.4, 2.5, Z - 0.1), Vector3(4.6, 0.5, 0.08), "nboard", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		b.tube(Vector3(-0.4 + side * 2.3, 2.5, Z - 0.14), Vector3(-0.4 + side * 2.3, 2.5, Z - 0.06), 0.25, 0.25, "nboard", Role.WOOD, {"sides": 16, "exact": true, "joined": true})
	WardPeriod.lettering(b, "BAIT", Vector3(-1.95, 2.36, Z), 0.28, "namber", "cloth2", Role.LAMP, 0.02)
	WardPeriod.lettering(b, "NOODLES", Vector3(0.45, 2.36, Z), 0.28, "ncream", "cloth2", Role.LAMP, 0.02)

static func _along_the_walls(b: WardKit) -> void:
	const TANK_X := -HALF.x + 0.4
	b.box(Vector3(TANK_X, 0.4, 1.0), Vector3(0.62, 0.8, 1.85), "wood", Role.WOOD)
	b.box(Vector3(TANK_X, 1.18, 1.0), Vector3(0.5, 0.75, 1.7), "tarp1", Role.TANK, EXACT)
	b.box(Vector3(TANK_X, 1.58, 1.0), Vector3(0.56, 0.08, 1.78), "frame", Role.WOOD, EXACT)
	for i in 3:
		b.ball(Vector3(TANK_X + 0.26, 1.0 + i * 0.18, 0.5 + i * 0.4), Vector3(0.03, 0.07, 0.14), "namber", Role.LAMP, {"sides": 6})
		b.tube(Vector3(TANK_X + 0.26, 0.82, 0.4 + i * 0.55), Vector3(TANK_X + 0.26, 1.2, 0.45 + i * 0.55), 0.03, 0.012, "leaf2", Role.LEAF)
	b.push(HALF.x, 0, 0.3, -PI / 2.0)
	WardPeriod.jukebox(b, Vector3.ZERO, 1.1, 0.62)
	b.pop()
	const FRIDGE_X := HALF.x - 0.21
	const FRIDGE_Z := 2.35
	b.box(Vector3(FRIDGE_X, 0.95, FRIDGE_Z), Vector3(0.42, 1.9, 1.05), "tank2", Role.TANK, EXACT)
	b.box(Vector3(FRIDGE_X - 0.215, 1.05, FRIDGE_Z), Vector3(0.03, 1.5, 0.88), "nboard", Role.TANK, EXACT)
	b.box(Vector3(FRIDGE_X - 0.235, 1.72, FRIDGE_Z), Vector3(0.03, 0.05, 0.8), "nsalv", Role.LAMP, EXACT)
	b.glow(Vector3(FRIDGE_X - 0.45, 1.6, FRIDGE_Z), "nsalv", 0.35, 0.1)
	for i in 3:
		b.box(Vector3(FRIDGE_X - 0.27, 0.45 + i * 0.4, FRIDGE_Z), Vector3(0.12, 0.03, 0.86), "steel", Role.METAL, EXACT)
		for k in 4:
			WardPeriod.tub(b, Vector3(FRIDGE_X - 0.28, 0.465 + i * 0.4, FRIDGE_Z - 0.3 + k * 0.2), 0.06, JARS[(i + k) % 4])
	for i in 4:
		var rod := Vector3(-HALF.x + 0.1, 1.95 + i * 0.1, 0.1)
		b.tube(rod, rod + Vector3(0, 0, 2.1), 0.022, 0.010, "wood2" if i % 2 else "funnel", Role.WOOD)
	for z: float in [0.4, 1.7]:
		b.box(Vector3(-HALF.x + 0.05, 2.1, z), Vector3(0.1, 0.5, 0.06), "wood2", Role.WOOD, EXACT)
	# Mei's photograph, and a candle under it
	b.box(Vector3(-HALF.x + 0.04, 1.8, -0.8), Vector3(0.05, 0.5, 0.4), "funnel", Role.WOOD, EXACT)
	b.box(Vector3(-HALF.x + 0.08, 1.8, -0.8), Vector3(0.03, 0.38, 0.28), "glass", Role.TANK, EXACT)
	b.box(Vector3(-HALF.x + 0.12, 1.4, -0.8), Vector3(0.2, 0.04, 0.36), "wood2", Role.WOOD)
	b.lamp(Vector3(-HALF.x + 0.14, 1.48, -0.8), 0.05, "lamp", 0.2)
	b.push(HALF.x, 1.75, -1.3, -PI / 2.0)
	WardPeriod.clock(b, Vector3.ZERO, 0.36)
	b.pop()
	b.push(-HALF.x, 1.45, 2.65, PI / 2.0)
	WardPeriod.payphone(b, Vector3.ZERO)
	b.pop()
	b.pot(Vector3(-3.9, 0, 3.0), 0.8, 4)
	b.pot(Vector3(3.8, 0, -1.0), 0.7, 9)

static func _lanterns(b: WardKit) -> void:
	for x: float in [-3.3, 3.3]:
		WardPeriod.globe(b, Vector3(x, HEIGHT - 0.6, -0.6), 0.19, HEIGHT, "lamp", 1.0)
