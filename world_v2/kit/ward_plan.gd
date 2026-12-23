class_name WardPlan
extends RefCounted
# Where everything in the ward stands: metres, y up, water at 0, the city towards -z. build() pours the lot into
# parts, in the reference's order, so its random sequence comes out the same.

const Role := WardPalette.Role
const EXACT := {"exact": true}
const TURN_A := 0.4363
const TURN_B := 0.349
const CORNER_A := Vector2(-12.3, 1.6)
const CORNER_B := Vector2(5.8, -14)
const MAIN_BRIDGE_Y := 8.1
# The galleries: how far out their middles run from the wall, clear of the balconies, and how wide they are
const GALLERY_OUT := 2.3
const GALLERY_WIDTH := 1.35
const GALLERY_A_Y := 2.0
const GALLERY_B_Y := 5.0
static var SOUP_SIGN := Vector3(face_b(10.6).x - 2.9, 6.8, face_b(10.6).y + 1.6)  # The ramen bowl in neon
const GALLERY_A_FROM := 1.4
const GALLERY_A_TO := 13.9
const GALLERY_B_FROM := 0.6
const GALLERY_B_TO := 14.4
# Metres along tower A's front where the stair comes up from the landing, and along B's where the ladder and Rui's counter are
const STAIR_U := 5.9
const STAIR_WIDTH := 1.1
const STAIR_RUN := 1.95
const LADDER_U := 12.7
const COUNTER_U := 7.5
const DOOR_GATE := 0.62
const LANDING_Y := 0.5
const RAFT := Vector2(-4.35, -22.55)
const RAFT_FLOAT := Vector2(-1.39, -23.45)
const RAFT_TURN := 0.3
# Red to one side of the channel, green to the other: where each floats, and its paint
const BUOYS := [[Vector2(-10.5, -25.2), "nred"], [Vector2(8.0, -17.4), "njade"], [Vector2(3.4, -29.0), "nred"]]
# Strings of floats across gaps too tight for a boat
const BOOMS := [[Vector2(2.9, -26.4), Vector2(-0.8, -25.5)]]
const CRANE_BRIDGE := [Vector3(-5.05, 8.1, -38.35), Vector3(2.95, 8.4, -27.7)]

const PLAN_A := {
	"1,0": "tank", "1,1": "door", "1,2": "cage", "1,3": "win", "1,4": "garden",
	"2,0": "shop", "2,1": "cage", "2,2": "garden", "2,3": "wash", "2,4": "cage",
	"3,0": "garden", "3,1": "win", "3,2": "door", "3,3": "shop", "3,4": "patch",
	"4,0": "cage", "4,1": "garden", "4,2": "cage", "4,3": "garden", "4,4": "win",
	"5,1": "wash", "5,2": "garden", "5,3": "cage", "5,4": "door", "6,3": "tank", "6,4": "garden",
}
const PLAN_B := {
	"1,0": "cage", "1,1": "garden", "1,2": "win", "1,3": "cage", "1,4": "wash",
	"2,0": "door", "2,1": "win", "2,2": "rui", "2,3": "door", "2,4": "garden",
	"3,0": "garden", "3,1": "cage", "3,2": "garden", "3,3": "tank", "3,4": "door",
	"4,0": "wash", "4,1": "garden", "4,2": "cage", "4,3": "cage", "4,4": "garden",
	"5,0": "cage", "5,1": "door", "5,2": "wash", "5,3": "garden",
}

# A point u metres along tower A's or B's canal face, as x and z
static func face_a(u: float) -> Vector2:
	return Vector2(CORNER_A.x + u * sin(TURN_A), CORNER_A.y - u * cos(TURN_A))

static func face_b(u: float) -> Vector2:
	return Vector2(CORNER_B.x + u * sin(TURN_B), CORNER_B.y + u * cos(TURN_B))

static func on_a(u: float, y: float, dx := 0.0, dz := 0.0) -> Vector3:
	var p := face_a(u)
	return Vector3(p.x + dx, y, p.y + dz)

static func on_b(u: float, y: float, dx := 0.0, dz := 0.0) -> Vector3:
	var p := face_b(u)
	return Vector3(p.x + dx, y, p.y + dz)

# The same, so far out from the wall
static func out_from_a(u: float, out: float, y: float) -> Vector3:
	return on_a(u, y, cos(TURN_A) * out, sin(TURN_A) * out)

static func out_from_b(u: float, out: float, y: float) -> Vector3:
	return on_b(u, y, -cos(TURN_B) * out, sin(TURN_B) * out)

static func stair_top() -> Vector3:
	return out_from_a(STAIR_U, GALLERY_OUT + GALLERY_WIDTH * 0.5, GALLERY_A_Y)

static func stair_foot() -> Vector3:
	return out_from_a(STAIR_U, GALLERY_OUT + GALLERY_WIDTH * 0.5 + STAIR_RUN, LANDING_Y)

# The towers' own frames: x along the front, z out of it
static func push_tower_a(b: WardMesher) -> void:
	b.push(CORNER_A.x, 0, CORNER_A.y, PI / 2.0 - TURN_A)

static func push_tower_b(b: WardMesher) -> void:
	b.push(CORNER_B.x, 0, CORNER_B.y, -(PI / 2.0 - TURN_B))

static func push_tower_c(b: WardMesher) -> void:
	b.push(-18.2, 0, -37.1, 0.21)

static func build(b: WardKit) -> void:
	_towers(b)
	_walkways(b)
	_across_the_gap(b)
	_bridge_life(b)
	_landing(b)
	_afloat(b)
	_drowned_block(b)
	b.begin_part("lookout_rail")
	_lookout_rail(b)
	b.end_part()
	b.begin_part("signs")
	WardSigns.build(b)
	b.end_part()
	WardCrane.build(b)
	b.begin_part("city_wall")
	WardCity.build(b)
	b.end_part()

static func _towers(b: WardKit) -> void:
	push_tower_a(b)
	b.begin_part("tower_a")
	b.box(Vector3(7.5, 0, -6.5), Vector3(15, 48, 13), "wallA", Role.WALL, EXACT)
	b.facade(15, -7, 7, 11, PLAN_A, {"lit": ["-2,3", "-3,1", "-5,4", "-2,1"]})
	b.add_on(_supergraphic_front.bind(b))
	b.roof(15, 13, 24, 3, {"tanks": [[3, -3, 1.6], [12.4, -2.6, 1.3]], "solar": [[6, -2, 3]], "masts": [[9.8, -1, 5]], "trees": [[13.8, -1.2, 1.6]]})
	b.pop()
	b.push(CORNER_A.x - 13.0 * cos(TURN_A), 0, CORNER_A.y - 13.0 * sin(TURN_A), -TURN_A)
	b.facade(13, -3, 7, 29, {}, {"lit": ["-2,2"]})
	b.add_on(_supergraphic_end.bind(b, false))
	b.pop()
	b.end_part()
	push_tower_b(b)
	b.begin_part("tower_b")
	b.box(Vector3(7.5, -3.75, -6.5), Vector3(15, 40.5, 13), "wallB", Role.WALL, EXACT)
	b.facade(15, -7, 5, 53, PLAN_B, {"lit": ["-2,1", "-4,2", "-3,3"]})
	b.add_on(_supergraphic_front.bind(b))
	b.roof(15, 13, 16.5, 8, {"tanks": [[2.2, -2.4, 1.35], [5.6, -4.6, 1.7]], "solar": [[8.6, -1.6, 2]], "huts": [[11.5, -3, 3.0, 2.6, "sheet2"]],
		"masts": [[7.2, -1, 4.4], [1, -1, 3]], "trees": [[4, -1.1, 1.5]]})
	b.pop()
	b.push(CORNER_B.x + 15.0 * sin(TURN_B), 0, CORNER_B.y + 15.0 * cos(TURN_B), TURN_B)
	b.facade(13, -3, 5, 67, {}, {"lit": ["-2,1"]})
	b.add_on(_supergraphic_end.bind(b, true))
	b.pop()
	b.end_part()
	push_tower_c(b)
	b.begin_part("tower_c")
	b.box(Vector3(7, 1.5, -6), Vector3(14, 51, 12), "wallC", Role.WALL, EXACT)
	b.facade(14, -4, 8, 83, {}, {"lit": ["-2,3"], "glow": 0.5})
	b.roof(14, 12, 27, 5, {"tanks": [[11, -3, 1.8]], "solar": [[4, -2, 3]], "masts": [[8, -2, 6]], "huts": [[3, -6, 3.0, 2.4, "sheet1"]]})
	b.end_part()
	b.pop()

# Three painted bands that come up out of the water on tower A, run round to the canal, and go down again on tower B
const SUPERGRAPHIC := ["cloth2", "cloth1", "cloth4"]
const SUPERGRAPHIC_Y := 14.1
const SUPERGRAPHIC_BAND := 0.68

static func _supergraphic_front(b: WardKit) -> void:
	WardPeriod.supergraphic(b, [Vector2(0, SUPERGRAPHIC_Y), Vector2(15, SUPERGRAPHIC_Y)], SUPERGRAPHIC_BAND, SUPERGRAPHIC)

static func _supergraphic_end(b: WardKit, goes_down: bool) -> void:
	const BEND := 2.6
	const WIDTH := 13.0
	const DOWN_AT := 9.75
	var line := PackedVector2Array([Vector2(DOWN_AT, 1.4)])
	for i in 13:
		var a := PI - PI / 2.0 * i / 12.0
		line.append(Vector2(DOWN_AT + BEND, SUPERGRAPHIC_Y - BEND) + Vector2(cos(a), sin(a)) * BEND)
	line.append(Vector2(WIDTH, SUPERGRAPHIC_Y))
	if goes_down:
		for i in line.size():
			line[i].x = WIDTH - line[i].x
		line.reverse()
	WardPeriod.supergraphic(b, line, SUPERGRAPHIC_BAND, SUPERGRAPHIC)

static func _walkways(b: WardKit) -> void:
	b.begin_part("main_bridge")
	var a := main_bridge_start()
	var c := main_bridge_end()
	b.walkway(a, c, 1.35, 5, {"sag": 0.28, "truss": true, "bare_side": 1.0, "panels": 0.12, "gates": [[-1.0, 0.0, doorway_corner(a, c, 1.35, -1.0, 0).y]]})
	b.cable(a + Vector3(0.35, 0.95, 0.68), c + Vector3(-1.75, 0.95, 0.5), 0.33, 0.025, "rope", 14)
	b.add_on(func() -> void:
		for foot: Vector3 in [a + Vector3(0.35, 0, 0.68), c + Vector3(-1.75, 0, 0.5)]:
			b.box(foot + Vector3(0, 0.4, 0), Vector3(0.08, 1.2, 0.08), "wood2", Role.WOOD))
	b.add_on(_bridge_tubes.bind(b, a, c))
	b.end_part()
	b.begin_part("high_bridge")
	a = on_a(12.6, 14.1, 0.5)
	c = on_b(4.4, 14.1, -0.5)
	b.walkway(a, c, 1.2, 17, {"sag": 0.5, "gates": [[-1.0, 0.0, doorway_corner(a, c, 1.2, -1.0, 0).y]]})
	b.end_part()
	b.begin_part("gallery_a")
	b.walkway(out_from_a(GALLERY_A_FROM, GALLERY_OUT, GALLERY_A_Y), out_from_a(GALLERY_A_TO, GALLERY_OUT, GALLERY_A_Y), GALLERY_WIDTH, 23,
		{"sag": 0.0, "closed": [0, 1], "gates": [_gate(-1.0, 4.5, DOOR_GATE, GALLERY_A_FROM), _gate(1.0, STAIR_U, STAIR_WIDTH * 0.5, GALLERY_A_FROM)]})
	for i in 5:
		b.tube(out_from_a(1.8 + i * 2.95, GALLERY_OUT, -9), out_from_a(1.8 + i * 2.95, GALLERY_OUT, GALLERY_A_Y), 0.1, 0.1, "rust" if i % 2 else "wood2", Role.WOOD)
	b.end_part()
	b.begin_part("gallery_b")
	b.walkway(out_from_b(GALLERY_B_FROM, GALLERY_OUT, GALLERY_B_Y), out_from_b(GALLERY_B_TO, GALLERY_OUT, GALLERY_B_Y), GALLERY_WIDTH, 31,
		{"sag": 0.0, "closed": [0, 1], "gates": [_gate(-1.0, 1.5, DOOR_GATE, GALLERY_B_FROM), _gate(-1.0, 10.5, DOOR_GATE, GALLERY_B_FROM),
			_gate(-1.0, COUNTER_U, 1.3, GALLERY_B_FROM)]})
	for i in 5:
		b.tube(on_b(1.5 + i * 3, 3, -0.1), out_from_b(1.5 + i * 3, GALLERY_OUT, GALLERY_B_Y - 0.1), 0.05, 0.05, "rust")
	b.ladder(out_from_b(LADDER_U, GALLERY_OUT - 0.52, GALLERY_B_Y), out_from_b(LADDER_U, GALLERY_OUT - 0.45, MAIN_BRIDGE_Y + 0.9))
	b.ladder(out_from_b(GALLERY_B_TO + 0.12, 1.95, -1), out_from_b(GALLERY_B_TO + 0.12, 1.95, GALLERY_B_Y))
	b.end_part()
	b.begin_part("crane_bridge")
	b.walkway(CRANE_BRIDGE[0], CRANE_BRIDGE[1], 1.2, 43, {"sag": 0.35})
	b.add_on(_crane_bridge_landing.bind(b))
	b.end_part()

# Bent tube along the main bridge's keel: magenta to the open water, cyan behind
static func _bridge_tubes(b: WardKit, a: Vector3, c: Vector3) -> void:
	const PIECES := 10
	var across := Vector3(a.z - c.z, 0, c.x - a.x).normalized()
	for side: float in [-1.0, 1.0]:
		var paint := "npink" if side > 0.0 else "njade"
		var line: Array[Vector3] = []
		for i in PIECES + 1:
			line.append(WardMesher.along_cable(a, c, 0.28, i / float(PIECES)) + across * side * 0.49 - Vector3(0, 1.02, 0))
		b.neon(line, 0.045, paint, 0.1)
		for i: int in [2, 5, 8]:
			b.glow(line[i] - Vector3(0, 0.6, 0), paint, 0.8, 0.1)

static func _gate(side: float, u: float, half: float, starts_at: float) -> Array:
	return [side, u - half - starts_at, u + half - starts_at]

static func main_bridge_start() -> Vector3:
	return on_a(6.6, MAIN_BRIDGE_Y, 0.8, 0.4)

static func main_bridge_end() -> Vector3:
	return on_b(12.2, MAIN_BRIDGE_Y - 0.1, -0.9, 0.3)

# Where the edge of a bridge leaves the front of the doorstep it starts from: metres along the tower, metres along the bridge
static func doorway_corner(from: Vector3, to: Vector3, width: float, side: float, tower: int) -> Vector2:
	var wall := Vector2(cos(TURN_A), sin(TURN_A)) if tower == 0 else Vector2(-cos(TURN_B), sin(TURN_B))
	var face := face_a if tower == 0 else face_b
	var way := Vector2(to.x - from.x, to.z - from.z).normalized()
	var edge: Vector2 = Vector2(from.x, from.z) + way.orthogonal() * side * width * 0.48 - face.call(0.0)
	var along := (float(WardMore.BRIDGE_REACH[tower]) - edge.dot(wall)) / way.dot(wall)
	return Vector2((edge + way * along).dot(face.call(1.0) - face.call(0.0)), along)

# A bracketed platform on tower C for the bridge to start from
static func _crane_bridge_landing(b: WardKit) -> void:
	push_tower_c(b)
	b.box(Vector3(13.0, 8.0, 0.75), Vector3(1.9, 0.16, 1.6), "steel", Role.METAL)
	for side: float in [-0.8, 0.8]:
		b.tube(Vector3(13.0 + side, 6.8, 0.0), Vector3(13.0 + side, 7.95, 1.4), 0.05, 0.05, "rust")
	for x: float in [12.08, 13.92]:
		for z: float in [0.1, 1.5]:
			b.box(Vector3(x, 8.6, z), Vector3(0.07, 1.1, 0.07), "wood2", Role.METAL)
		b.box(Vector3(x, 9.1, 0.8), Vector3(0.06, 0.06, 1.5), "wood", Role.METAL)
	b.pop()

static func _across_the_gap(b: WardKit) -> void:
	b.begin_part("lines")
	b.washing(on_a(11, 12.6, 0.4), Vector3(-2.2, 14.05, -9.6), 0.12, 4, 7)
	b.washing(Vector3(4.2, 14.0, -9.9), Vector3(7, 14.05, -10), 0.08, 3, 9)
	var a := on_a(4.5, 11.9, 1.6, 0.6)
	var c := on_b(13.4, 11.2, -1.4, 0.4)
	b.cable(a, c, 1.0, 0.018, "cable", 16)
	for i in range(1, 12):
		b.lamp(WardMesher.along_cable(a, c, 1.0, i / 12.0) - Vector3(0, 0.13, 0), 0.095, ["namber", "nred", "ncream", "njade", "npink"][i % 5], 0.5)
	b.end_part()
	b.begin_part("washing_line")
	a = Vector3(-3.9, MAIN_BRIDGE_Y + 2.02, -2.35)
	c = Vector3(4.3, MAIN_BRIDGE_Y + 1.98, -2.25)
	for p: Vector3 in [a, c]:
		b.tube(Vector3(p.x, MAIN_BRIDGE_Y - 0.4, p.z - 0.1), Vector3(p.x, p.y + 0.15, p.z - 0.1), 0.045, 0.045, "wood2", Role.WOOD)
	b.washing(a, c, 0.12, 8, 99, Vector2(0.36, 0.8))
	b.add_on(func() -> void:
		for p: Vector3 in [a, c]:
			b.box(Vector3(p.x, MAIN_BRIDGE_Y - 0.32, p.z - 0.42), Vector3(0.1, 0.1, 0.75), "wood2", Role.WOOD))
	b.end_part()
	b.begin_part("lines")
	for line: Array in [[5, 19, 10, 16.6, 2.0], [9, 20.5, 6, 16.8, 1.4], [9.4, 20.3, 6.2, 16.6, 2.3], [14.8, 18, 0.5, 17.6, 1.2], [8, 6.6, 14, 6.9, 1.0]]:
		b.cable(on_a(line[0], line[1], 0.2), on_b(line[2], line[3], -0.2), line[4], 0.028)
	b.add_on(func() -> void: b.tube(on_b(0.5, 16.6, -0.2), on_b(0.5, 17.7, -0.2), 0.05, 0.05, "steel"))
	b.cable(on_a(15, 17), Vector3(-5, 20, -39), 2.0, 0.04)
	b.cable(on_a(15, 20), Vector3(-6, 24, -39), 2.2, 0.04)
	b.cable(on_b(0, 14), Vector3(3.5, 8.6, -27), 1.4, 0.035)
	b.cable(on_b(0, 9), Vector3(3.5, 8, -27), 1.0, 0.035)
	var rack := on_b(8.7, 9.2, -0.4, 0.15)
	b.push(rack.x, rack.y, rack.z, -(PI / 2.0 - TURN_B))
	b.box(Vector3(0, 0.6, 0.3), Vector3(1.1, 1.5, 0.5), "sheet3", Role.METAL)
	for i in 4:
		var x := -0.35 + i * 0.24
		b.box(Vector3(x, 1.45, 0.35), Vector3(0.18, 0.3, 0.22), "rubber", Role.METAL)
		b.cable(Vector3(x, 1.55, 0.35), Vector3(-1.6 + i, 4 + i * 0.4, 0.2), 0.5, 0.02, "cable", 6)
	b.lamp(Vector3(0.3, 0.8, 0.6), 0.07)
	b.pop()
	b.end_part()

static func _bridge_life(b: WardKit) -> void:
	const HANGER_SHAPES := 26
	const HANGER_RANDOMS := 40
	var y := MAIN_BRIDGE_Y
	b.begin_part("main_bridge")
	for p: Vector2 in [Vector2(-7.4, 0.9), Vector2(-6.7, 0.7), Vector2(6.4, 0.95), Vector2(7.1, 0.75)]:
		b.pot(Vector3(p.x, y - 0.05, -3.15), p.y, int(snappedf(p.x * 3.0, 0.01)))
	b.box(Vector3(1.35, y + 0.12, -2.5), Vector3(0.75, 0.42, 0.5), "sheet3", Role.WOOD)
	b.ball(Vector3(1.35, y + 0.38, -2.5), Vector3(0.34, 0.2, 0.24), "cloth1", Role.CLOTH, {"lump": 0.3, "sides": 7})
	b.add_on(func() -> void: b.box(Vector3(1.35, y - 0.2, -2.6), Vector3(0.85, 0.26, 0.6), "wood", Role.WOOD))
	b.pillar(Vector3(-5.2, y - 0.05, -2.6), 0.2, 0.2, 0.5, "tank", Role.TANK)
	b.pillar(Vector3(-4.75, y - 0.05, -2.7), 0.2, 0.2, 0.45, "cloth4", Role.TANK)
	b.end_part()
	b.skip(HANGER_SHAPES, HANGER_RANDOMS)
	b.begin_part("washing_line")
	b.cloth(Vector3(-0.55, y + 1.93, -2.3), 0.95, 1.15, "cloth1")
	b.end_part()

# What Hex has mended, or nearly: casing, what's on, its light
const HEX_SCREENS := [
	[["sheet1", "wave"], ["cloth1", "dead"], ["sheet2", "bars", "ncream"], ["sheet1", "plain", "namber"], ["tank", "wave", "npink"]],
	[["sheet2", "plain", "njade"], ["tank", "wave", "namber"], ["cloth4", "mark", "npink"], ["cloth1", "wave"], ["rust", "dead"]],
	[["cloth4", "bars", "ncream"], ["rust", "wave", "njade"], ["sheet1", "dead"], ["sheet2", "wave", "npink"], ["cloth1", "plain", "njade"]],
]

static func _landing(b: WardKit) -> void:
	b.push(-5.7, 0, -2.3, -0.05)
	b.begin_part("landing")
	for i in 4:
		for side: float in [-1.0, 1.0]:
			b.tube(Vector3(-3 + i * 2, 0.02, side * 0.95 - 0.4), Vector3(-3 + i * 2, 0.02, side * 0.95 + 0.4), 0.34, 0.34,
				"tank" if i % 2 else "rust", Role.TANK, {"sides": 9})
	for i in 13:
		b.box(Vector3(-3.6 + i * 0.6, 0.44, (b.rng.next() - 0.5) * 0.15), Vector3(0.52, 0.1, 3 + (b.rng.next() - 0.5) * 0.3),
			"wood" if b.rng.next() < 0.5 else "wood2", Role.WOOD)
	for p: Vector2 in [Vector2(-3.6, 1.35), Vector2(3.6, 1.35), Vector2(3.6, -1.35)]:
		b.pillar(Vector3(p.x, -7, p.y), 0.13, 0.12, 9.4, "wood2", Role.WOOD)
		b.pillar(Vector3(p.x, 2.4, p.y), 0.16, 0.05, 0.15, "tank2", Role.TANK)
	b.box(Vector3(-1, 0.85, -0.7), Vector3(1.2, 0.8, 0.7), "wood", Role.WOOD)
	b.pillar(Vector3(0.6, 0.48, -0.9), 0.3, 0.3, 0.8, "tank", Role.TANK)
	b.box(Vector3(1.5, 0.7, -0.8), Vector3(0.7, 0.45, 0.6), "sheet2", Role.WOOD, {"turn_y": 0.3})
	b.mute(b.pot.bind(Vector3(2.4, 0.5, -1), 0.8, 2))
	b.lamp(Vector3(3.6, 2.75, 1.35), 0.15, "lamp", 1.6)
	b.box(Vector3(-0.9, 1.4, -0.7), Vector3(0.4, 0.3, 0.4), "cloth4", Role.TANK)
	b.add_on(func() -> void:
		for z: float in [-1.2, 1.2]:
			b.box(Vector3(0, 0.33, z), Vector3(7.7, 0.14, 0.14), "wood2", Role.WOOD)
		WardPeriod.pump(b, Vector3(2.45, 0.49, -0.95), "sheet1")
		WardPeriod.harbour_mark(b, Vector3(-1, 0.88, -0.32), 0.24, false)
		WardPeriod.crt_wall(b, Vector3(0.95, 0, -1.66), 5, 1.25, 0.52, HEX_SCREENS))
	b.end_part()
	b.pop()
	b.begin_part("landing_stair")
	var top := stair_top()
	var foot := stair_foot()
	for i in 7:
		b.box(top.lerp(foot, (i + 0.5) / 7.0) - Vector3(0, 0.03, 0), Vector3(0.34, 0.07, STAIR_WIDTH), "wood", Role.WOOD, {"turn_y": -TURN_A})
	b.add_on(_stair_sides.bind(b, top, foot))
	b.end_part()

# Stringers under the treads and a rail up each side
static func _stair_sides(b: WardKit, top: Vector3, foot: Vector3) -> void:
	var across := Vector3(sin(TURN_A), 0, -cos(TURN_A)) * STAIR_WIDTH * 0.5
	for side: float in [-1.0, 1.0]:
		var a := top + across * side
		var c := foot + across * side
		b.tube(a - Vector3(0, 0.12, 0), c - Vector3(0, 0.08, 0), 0.06, 0.06, "wood2", Role.WOOD)
		for t: float in [0.0, 1.0]:
			var post := a.lerp(c, t)
			b.box(post + Vector3(0, 0.45, 0), Vector3(0.08, 1.15, 0.08), "wood2", Role.WOOD)
		b.tube(a + Vector3(0, 0.98, 0), c + Vector3(0, 0.98, 0), 0.04, 0.04, "wood", Role.WOOD)

static func _afloat(b: WardKit) -> void:
	var skiff := out_from_b(6.6, 1.55, 0)
	b.push(skiff.x, 0, skiff.z, TURN_B - PI / 2.0)
	b.begin_part("skiff")
	b.box(Vector3(0, 0.2, 0), Vector3(2.9, 0.45, 1), "cabin2", Role.WOOD)
	b.box(Vector3(0, 0.45, 0), Vector3(2.5, 0.1, 0.75), "wood2", Role.WOOD)
	b.box(Vector3(1.6, 0.32, 0), Vector3(0.6, 0.35, 0.7), "cabin2", Role.WOOD, {"turn_z": 0.35})
	b.end_part()
	b.pop()
	b.push(RAFT.x, 0, RAFT.y, RAFT_TURN)
	b.begin_part("raft_garden")
	b.box(Vector3(0, 0.12, 0), Vector3(4, 0.3, 2.6), "wood", Role.WOOD)
	for i in 8:
		b.plant(Vector3(-1.5 + i % 4, 0.3, -0.6 + (i >> 2) * 1.2), 0.75, i + 20)
	b.box(Vector3(1.5, 1, 0), Vector3(0.06, 1.7, 0.06), "wood2", Role.WOOD)
	b.add_on(_grow_tent.bind(b))
	b.end_part()
	b.pop()

# Hoops over the raft's plants, with grow lights along them, and something for Bo to watch
static func _grow_tent(b: WardKit) -> void:
	const HOOPS := [-1.75, -0.35, 1.05]
	const HALF := 1.12
	const TALL := 1.55
	const FLOOR := 0.27
	const PIECES := 8
	for x: float in HOOPS:
		for i in PIECES:
			var p := Vector3(x, FLOOR + sin(PI * i / PIECES) * TALL, cos(PI * i / PIECES) * HALF)
			var q := Vector3(x, FLOOR + sin(PI * (i + 1) / PIECES) * TALL, cos(PI * (i + 1) / PIECES) * HALF)
			b.tube(p, q, 0.035, 0.035, "cloth1", Role.METAL)
	for i: int in [2, 4, 6]:
		var a := PI * i / PIECES
		var at := Vector3(0, FLOOR + sin(a) * (TALL - 0.05), cos(a) * (HALF - 0.05))
		b.neon([at + Vector3(HOOPS[0], 0, 0), at + Vector3(HOOPS[2], 0, 0)], 0.05, "npink", 0.05)
		b.glow(at + Vector3(-0.35, -0.3, 0), "npink", 1.3, 0.05)
	WardPeriod.stripes(b, Vector3(0, 0.21, 1.33), 3.9, 0.09, ["cloth4", "sheet2", "cloth1"])
	WardPeriod.telly(b, Vector3(1.68, 0.27, 0.72), 0.4, "sheet2", "njade")
	for i in 3:
		WardPeriod.tin(b, Vector3(1.75, 0.27, -0.35 - i * 0.3), 0.1, 0.2, ["cloth4", "sheet1", "cloth2"][i])

static func _drowned_block(b: WardKit) -> void:
	b.push(0.6, 0, -2, 0.12)
	b.begin_part("drowned_block")
	b.box(Vector3(0, -14.6, 0), Vector3(13, 17, 16), "slab", Role.WALL, EXACT)
	for i in 3:
		var x := -4.0 + i * 4
		b.box(Vector3(x, -5.9, 1.5), Vector3(2.2, 0.5, 5), "wallC", Role.WALL, EXACT)
		b.box(Vector3(x, -5.62, 1.5), Vector3(1.7, 0.1, 4.4), "lit" if i == 1 else "glass", Role.LIT if i == 1 else Role.GLASS, EXACT)
		for e in 4:
			b.box(Vector3(x, -5.54, -0.1 + e * 1.05), Vector3(1.75, 0.09, 0.1), "deep", Role.DEEP, EXACT)
		b.box(Vector3(x, -5.54, 1.5), Vector3(0.1, 0.09, 4.4), "deep", Role.DEEP, EXACT)
	b.push(0, -9.2, 8.02)
	for k in 4:
		for i in 5:
			var lit := (k * 5 + i) % 7 == 3
			b.box(Vector3(-5 + i * 2.5, -k * 3, 0), Vector3(1.6, 1.4, 0.1), "lit" if lit else "glass", Role.LIT if lit else Role.GLASS, EXACT)
	b.pop()
	b.box(Vector3(4.8, -5.2, -3), Vector3(1.6, 1.8, 1.6), "deep", Role.DEEP)
	b.end_part()
	b.pop()

# Where the reference's viewer stands
static func _lookout_rail(b: WardKit) -> void:
	const Y := 4.42
	const Z := 19.7
	b.tube(Vector3(-3, Y + 0.05, Z), Vector3(0.2, Y, Z), 0.035, 0.035, "steel")
	b.tube(Vector3(0.05, Y - 0.01, Z), Vector3(3, Y + 0.04, Z), 0.045, 0.045, "wood", Role.WOOD)
	for x: float in [-1.1, 0.02, 1.25]:
		b.tube(Vector3(x, 3, Z + 0.04), Vector3(x, Y + 0.06, Z + 0.04), 0.03, 0.03, "wood2", Role.WOOD)

# --- Machinery, each about its own origin ---

static func carriage(b: WardKit) -> void:
	b.box(Vector3.ZERO, Vector3(3.4, 1.3, 1.3), "deep", Role.DEEP)
	for i in 4:
		b.box(Vector3(-1.2 + i * 0.8, 0.2, 0.67), Vector3(0.5, 0.45, 0.06), "lit", Role.LIT, EXACT)
	b.box(Vector3(1.74, -0.1, 0), Vector3(0.06, 0.4, 0.8), "lit", Role.LIT, EXACT)

static func fan(b: WardKit) -> void:
	for i in 5:
		b.push(0, 0, 0, i * 1.2566)
		b.box(Vector3(1.1, 0, 0), Vector3(1.9, 0.1, 0.6), "deep", Role.DEEP, {"turn_x": 0.35})
		b.pop()
	b.pillar(Vector3(0, -0.2, 0), 0.3, 0.3, 0.5, "deep", Role.DEEP)

static func turbine(b: WardKit) -> void:
	for i in 3:
		b.push(0, 0, 0, 0, 0, i * 2.0944)
		b.box(Vector3(0, 0.75, 0), Vector3(0.2, 1.4, 0.05), "tank2" if i else "sheet2", Role.SHEET)
		b.pop()
	b.ball(Vector3(0, 0, 0.05), Vector3.ONE * 0.13, "rust", Role.METAL, {"sides": 6})
	b.add_on(func() -> void: b.box(Vector3(0, 0, -0.1), Vector3(0.2, 0.2, 0.22), "steel", Role.METAL))
