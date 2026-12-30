class_name DrownedStreet
extends RefCounted
# A shopping street along the drowned main road: its shops, the cinema on the corner at its west end and the few signs still lit

const Role := WardPalette.Role
const EXACT := {"exact": true}
const ROAD := -14.6
const MIDDLE := Vector2(-232.0, 104.3)
const TURN := -0.22  # As the main road runs
const MURK := Vector2(46.0, 58.0)  # Metres from the middle, where its own light and murk start to go, and are gone
const LONG := 54.0  # Of a side's shops
const REACH := Vector2(-52.0, 46.0)  # How far the road is its own, west and east of the middle
const NORTH_AT := 17.0  # The middle of each side's shops, along the road
const SOUTH_AT := 10.5
const CINEMA := Vector2(-29.0, -25.0)  # The middle of its front
const CINEMA_TURN := 0.96  # Across the corner, to face whoever comes down the road
const CINEMA_SIZE := Vector2(30.0, 10.0)
const HALF := 12.0  # From the middle of the road to the shops
const WIDE := 12.6
const DEEP := 9.0
const LIT := 0.05
const LETTER := 1.12
const SIGN := Vector2(-37.0, -15.5)  # On the cinema's roof, by the road, with its name clear of the water
const SIGN_SIZE := Vector2(0.8, 2.2)
const SIGN_TOP := 8.4

# Name, paint, wall, height over the road, and what still works: "on", "failing" or "dead". West to east, as each side is walked
const NORTH := [["TAILOR", "ncream", "wallB", 10.3, "dead"], ["CHEMIST", "njade", "wallA", 11.2, "on"], ["NOODLES", "nred", "sheet2", 11.1, "on"], ["TOOLS", "ncream", "wallC", 10.7, "dead"]]
const SOUTH := [["BAKERY", "ncream", "wallA", 10.9, "dead"], ["BARBER", "namber", "wallB", 10.9, "on"], ["RECORDS", "npink", "wallC", 11.0, "dead"], ["TEA", "namber", "tarp1", 11.2, "failing"]]

# From along and across the road to the map
static func on_the_map(along: float, across: float) -> Vector2:
	return MIDDLE + Vector2(along, across).rotated(-TURN)

static func _along(side: float, i: int) -> float:
	return (NORTH_AT if side < 0.0 else SOUTH_AT) + (i - 1.5) * (WIDE + 0.9) * -side

# The ground each building covers: the shops, then the cinema
static func footprints() -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		for i in NORTH.size():
			var x := _along(side, i)
			found.append(PackedVector2Array([on_the_map(x - WIDE / 2.0, side * HALF), on_the_map(x + WIDE / 2.0, side * HALF),
				on_the_map(x + WIDE / 2.0, side * (HALF + DEEP)), on_the_map(x - WIDE / 2.0, side * (HALF + DEEP))]))
	var cinema := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, -1), Vector2(-0.5, -1)]:
		var on := CINEMA + (corner * CINEMA_SIZE).rotated(-CINEMA_TURN)
		cinema.append(on_the_map(on.x, on.y))
	found.append(cinema)
	return found

static func road() -> PackedVector2Array:
	return PackedVector2Array([on_the_map(REACH.x, -HALF), on_the_map(REACH.y, -HALF), on_the_map(REACH.y, HALF), on_the_map(REACH.x, HALF)])

static func draw(kit: WardKit) -> void:
	kit.push(MIDDLE.x, ROAD, MIDDLE.y, TURN)
	_road(kit)
	for side: float in [-1.0, 1.0]:
		var shops := NORTH if side < 0.0 else SOUTH
		for i in shops.size():
			kit.push(_along(side, i), 0, side * HALF, 0.0 if side < 0.0 else PI)
			_shop(kit, shops[i], i)
			kit.pop()
	_forecourt(kit)
	_cinema(kit)
	_cinema_sign(kit)
	kit.pop()

# Between the cinema's front and the road
static func _forecourt(kit: WardKit) -> void:
	var half := Vector2(CINEMA_SIZE.x / 2.0, 0).rotated(-CINEMA_TURN)
	var corners: Array[int] = []
	kit.start("slab", Role.WALL)
	for corner: Vector2 in [CINEMA - half, CINEMA + half, Vector2((CINEMA + half).x, -HALF)]:
		corners.append(kit.vertex(Vector3(corner.x, 0.15, corner.y), Vector3.UP, corner.x, corner.y))
	kit.triangle(corners[0], corners[1], corners[2])

static func _cinema_sign(kit: WardKit) -> void:
	const HIGH := 1.05
	var top := SIGN_TOP - ROAD
	kit.push(SIGN.x, 0, SIGN.y)
	for z: float in [-0.75, 0.75]:
		kit.pillar(Vector3(0, 10.0, z), 0.16, 0.14, top - 10.2, "steel", Role.METAL, {"sides": 6, "exact": true})
	kit.box(Vector3(0, top - 3.9, 0), Vector3(0.42, 7.8, 1.9), "nboard", Role.TANK, EXACT)
	for y: float in [top, top - 7.8]:
		kit.box(Vector3(0, y, 0), Vector3(0.6, 0.2, 2.1), "steel", Role.METAL, EXACT)
	for side: float in [-1.0, 1.0]:
		kit.push(side * 0.27, top - 0.25 - HIGH, 0, side * PI / 2.0)
		kit.neon_text("CINEMA", Vector3(-HIGH * 0.33, 0, 0), HIGH, "namber", {"stack": true, "comes_on": LIT, "slick": true, "radius": 0.085, "failing": [3]})
		kit.pop()
	kit.pop()

static func _road(kit: WardKit) -> void:
	var long := REACH.y - REACH.x
	var middle := (REACH.x + REACH.y) / 2.0
	kit.box(Vector3(middle, -0.2, 0), Vector3(long, 0.3, HALF * 2.0), "tank", Role.WALL, EXACT)
	kit.box(Vector3(NORTH_AT, 0.02, 1.6 - HALF), Vector3(LONG, 0.3, 3.2), "slab", Role.WALL, EXACT)
	kit.box(Vector3(SOUTH_AT, 0.02, HALF - 1.6), Vector3(LONG, 0.3, 3.2), "slab", Role.WALL, EXACT)
	for post: Array in [[-6.0, -1.0, true], [14.0, -1.0, true], [34.0, -1.0, false], [-14.0, 1.0, true], [6.0, 1.0, false], [26.0, 1.0, true]]:
		_street_lamp(kit, Vector3(post[0], 0.1, post[1] * (HALF - 2.8)), post[1], post[2])
	for i in 7:
		kit.box(Vector3(-12.0, -0.02, (i - 3) * 1.8), Vector3(3.4, 0.05, 0.9), "cloth1", Role.WALL, EXACT)
	for i in 14:
		var x := REACH.x + 5.0 + i * 6.4
		if absf(x + 12.0) > 4.0:
			kit.box(Vector3(x, -0.02, 0), Vector3(3.0, 0.05, 0.25), "cloth1", Role.WALL, EXACT)
	for parked: Array in [[Vector3(15.0, 0, 5.2), 0.05, "cloth4"], [Vector3(-22.0, 0, 5.0), 0.3, "cloth3"], [Vector3(24.5, 0, -5.4), PI, "cloth2"], [Vector3(-39.0, 0, 5.6), -0.1, "cloth5"]]:
		car(kit, parked[0], parked[1], parked[2])

static func _street_lamp(kit: WardKit, at: Vector3, side: float, works: bool) -> void:
	kit.pillar(at, 0.14, 0.08, 6.4, "steel")
	kit.tube(at + Vector3(0, 6.4, 0), at + Vector3(0, 6.7, -side * 1.6), 0.07, 0.07, "steel")
	kit.ball(at + Vector3(0, 6.5, -side * 1.7), Vector3(0.34, 0.2, 0.5), "ffd08a" if works else "nboard", Role.NEON if works else Role.TANK, {"sides": 8, "random": LIT})

static func _shop(kit: WardKit, shop: Array, number: int) -> void:
	var paint: String = shop[1]
	var high: float = shop[3]
	var works: bool = shop[4] != "dead"
	kit.box(Vector3(0, high / 2.0, -DEEP / 2.0), Vector3(WIDE, high, DEEP), shop[2], Role.WALL, EXACT)
	kit.box(Vector3(0, high, 0.1), Vector3(WIDE + 0.3, 0.4, 0.6), "slab", Role.WALL, EXACT)
	for storey in 3:
		for bay in 4:
			var at := Vector3((bay - 1.5) * 2.9, 5.2 + storey * 2.9, 0.05)
			if at.y > high - 1.0:
				continue
			kit.box(at, Vector3(1.9, 1.7, 0.14), "frame", Role.WALL, EXACT)
			_pane(kit, at + Vector3(0, 0, 0.06), Vector3(1.6, 1.4, 0.1), "b98240", works and (bay + storey * 2 + number) % 5 == 0)
			kit.box(at + Vector3(0, 0, 0.13), Vector3(0.08, 1.4, 0.06), "frame", Role.WALL, EXACT)
	_front(kit, shop, works)
	_blade(kit, shop[0], paint, shop[4], Vector3(-WIDE / 2.0 + 1.0, high - 0.4, 1.5))
	if shop[0] == "BARBER":
		_barbers_pole(kit, Vector3(1.6, 1.2, 0.6))

static func _front(kit: WardKit, shop: Array, works: bool) -> void:
	kit.box(Vector3(0, 3.45, 0.2), Vector3(WIDE - 0.6, 0.9, 0.3), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(0, 2.75, 1.1), Vector3(WIDE - 1.0, 0.08, 2.0), "tarp1" if works else "cloth3", Role.SHEET, {"turn_x": 0.35, "exact": true})
	var word: String = shop[0]
	kit.neon_text(word, Vector3(-word.length() * 0.3, 3.15, 0.42), 0.6, shop[1], {"comes_on": LIT, "slick": true, "dead": [] if works else range(word.length())})
	for x: float in [-3.6, 3.6]:
		if works:
			_pane(kit, Vector3(x, 1.5, 0.1), Vector3(4.0, 2.0, 0.1), "d99648", true)
			for i in 3:
				kit.box(Vector3(x - 1.0 + i, 1.5, 0.17), Vector3(0.09, 2.0, 0.06), "wood2", Role.WOOD, EXACT)
			for i in 4:
				kit.box(Vector3(x - 1.4 + i * 0.9, 0.85, 0.2), Vector3(0.5, 0.4 + (i % 3) * 0.2, 0.1), "nboard", Role.TANK, EXACT)
		else:
			for i in 8:
				kit.box(Vector3(x, 0.6 + i * 0.25, 0.1), Vector3(4.0, 0.21, 0.12), "steel", Role.SHEET, EXACT)
	_pane(kit, Vector3(0, 1.3, 0.1), Vector3(1.5, 2.4, 0.1), "9a6a34", works)

static func _cinema(kit: WardKit) -> void:
	kit.push(CINEMA.x, 0, CINEMA.y, CINEMA_TURN)
	kit.box(Vector3(0, 5.2, -CINEMA_SIZE.y / 2.0), Vector3(CINEMA_SIZE.x, 10.4, CINEMA_SIZE.y), "wallC", Role.WALL, EXACT)
	for i in 3:
		kit.box(Vector3(0, 10.4 + i * 0.35, -1.5), Vector3(18.0 - i * 4.0, 0.36, 3.4), "wallB", Role.WALL, EXACT)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.box(Vector3(side * (8.4 + i * 2.4), 7.2, 0.15), Vector3(0.7, 6.0, 0.5), "wallB", Role.WALL, EXACT)
		for i in 2:
			_pane(kit, Vector3(side * (9.6 + i * 2.4), 6.9, 0.05), Vector3(1.3, 3.6, 0.1), "a8622c", i == 0)
		kit.box(Vector3(side * 10.4, 2.0, 0.1), Vector3(3.2, 2.6, 0.12), "frame", Role.WALL, EXACT)
		_pane(kit, Vector3(side * 10.4, 2.0, 0.18), Vector3(2.8, 2.2, 0.08), "4a7f86" if side < 0.0 else "9a4a5e", true)
	kit.box(Vector3(0, 4.2, 1.8), Vector3(15.0, 1.3, 3.6), "nboard", Role.TANK, EXACT)
	_pane(kit, Vector3(0, 4.2, 3.63), Vector3(14.4, 0.95, 0.06), "c9a566", true)
	for i in 3:
		kit.box(Vector3(-4.2 + i * 4.0, 4.2 + (i % 2) * 0.05, 3.69), Vector3([2.6, 3.2, 1.8][i], 0.3, 0.04), "nboard", Role.TANK, EXACT)
	for i in 20:
		kit.ball(Vector3(-7.4 + i * 0.78, 3.45, 3.5), Vector3.ONE * 0.16, "ffd08a" if i % 5 else "nboard", Role.NEON if i % 5 else Role.TANK, {"sides": 6, "random": LIT})
	for i in 4:
		_pane(kit, Vector3(-4.2 + i * 2.8, 1.5, 0.08), Vector3(2.2, 2.7, 0.1), "b06c2c", true)
		kit.box(Vector3(-4.2 + i * 2.8, 1.5, 0.16), Vector3(0.12, 2.7, 0.08), "wood2", Role.WOOD, EXACT)
	kit.neon_text("CINEMA", Vector3(-5.9, 5.7, 0.7), 2.3, "npink", {"comes_on": LIT, "slick": true, "radius": 0.13, "failing": [3]})
	kit.pop()

static func _pane(kit: WardKit, at: Vector3, size: Vector3, paint: String, lit: bool) -> void:
	kit.box(at, size, paint if lit else "glass", Role.NEON if lit else Role.GLASS, {"exact": true, "random": LIT})

# A sign down the wall, sticking out to be read from along the street
static func _blade(kit: WardKit, word: String, paint: String, state: String, at: Vector3) -> void:
	var tall := word.length() * LETTER * 1.18 + 0.3
	kit.box(at - Vector3(0, tall / 2.0, 0), Vector3(0.22, tall, 1.8), "nboard", Role.TANK, EXACT)
	for y: float in [0.5, tall - 0.5]:
		kit.box(at - Vector3(0, y, 0.95), Vector3(0.1, 0.1, 0.9), "steel", Role.METAL, EXACT)
	var letters := range(word.length())
	for side: float in [-1.0, 1.0]:
		kit.push(at.x + side * 0.17, at.y - 0.2 - LETTER, at.z, side * PI / 2.0)
		kit.neon_text(word, Vector3(-LETTER * 0.33, 0, 0), LETTER, paint, {"stack": true, "comes_on": LIT, "slick": true, "radius": 0.1,
			"dead": letters if state == "dead" else [], "failing": [1, word.length() - 1] if state == "failing" else []})
		kit.pop()

static func _barbers_pole(kit: WardKit, at: Vector3) -> void:
	for i in 6:
		kit.pillar(at + Vector3(0, i * 0.28, 0), 0.2, 0.2, 0.28, ["nred", "ncream"][i % 2], Role.NEON, {"sides": 10, "exact": true, "random": LIT})
	for y: float in [-0.15, 1.68]:
		kit.pillar(at + Vector3(0, y, 0), 0.27, 0.27, 0.15, "steel", Role.METAL, {"sides": 10, "exact": true})

# Nose along local x. left_open: whoever was in it got out and ran
static func car(kit: WardKit, at: Vector3, turn: float, paint: String, left_open := false) -> void:
	kit.push(at.x, at.y, at.z, turn)
	kit.box(Vector3(0, 0.62, 0), Vector3(4.3, 0.6, 1.75), paint, Role.TANK, EXACT)
	kit.box(Vector3(-0.25, 1.15, 0), Vector3(2.3, 0.56, 1.5), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(-0.25, 1.46, 0), Vector3(2.0, 0.09, 1.52), paint, Role.TANK, EXACT)
	for x: float in [-1.35, 1.35]:
		for side: float in [-1.0, 1.0]:
			kit.tube(Vector3(x, 0.34, side * 0.7), Vector3(x, 0.34, side * 0.92), 0.34, 0.34, "rubber", Role.TANK, {"sides": 10, "exact": true})
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(2.16, 0.68, side * 0.6), Vector3(0.05, 0.18, 0.32), "cloth1", Role.TANK, EXACT)
		if left_open:
			kit.box(Vector3(0.75, 0.8, side * 1.35), Vector3(0.08, 0.95, 1.0), paint, Role.TANK, {"turn_y": side * -0.35, "exact": true})
	kit.pop()
