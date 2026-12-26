class_name RooftopKit
extends WardKit
# Draws RooftopPlan: the roof and its garden, the two bars, the neighbours close by and the drowned ward round it

const BULBS := ["namber", "ncream", "namber", "nred"]
const DEEP := -16.0
const RAIL_HIGH := 1.02
const CUSHIONS := {"cloth2": ["cloth4", "cloth1"], "cloth5": ["sheet2", "cloth4", "cloth1"], "cloth4": ["cloth2", "sheet1"]}  # By sofa
const Y := RooftopPlan.DECK_Y
const UP := RooftopPlan.GARDEN_Y

func _init() -> void:
	super(1974)

func build() -> void:
	for part: Array in [["roof", _roof_deck], ["floor", _floor], ["edges", _edges], ["garden", _garden], ["green", _green], ["rui", _rui], ["hex", _hex],
			["walls", _walls], ["middle", _middle], ["overhead", _overhead], ["neighbours", _neighbours], ["ruins", _drowned_ward]]:
		begin_part(part[0])
		(part[1] as Callable).call()
		end_part()

func _block(r: Rect2, from: float, to: float, paint: String, role := Role.WALL) -> void:
	box(Vector3(r.get_center().x, (from + to) / 2.0, r.get_center().y), Vector3(r.size.x, to - from, r.size.y), paint, role, EXACT)

func _rails(points: Array[Vector3]) -> void:
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var posts := maxi(1, roundi(a.distance_to(b) / 1.6))
		for k in posts + 1:
			box(a.lerp(b, float(k) / posts) + Vector3(0, RAIL_HIGH / 2.0, 0), Vector3(0.08, RAIL_HIGH, 0.08), "wood2", Role.METAL)
		for high: float in [0.52, RAIL_HIGH]:
			tube(a + Vector3(0, high, 0), b + Vector3(0, high, 0), 0.035, 0.035, "steel")

# --- The roof ---

func _roof_deck() -> void:
	const EDGE := RooftopPlan.PARAPET
	var deck := RooftopPlan.DECK
	_block(deck, DEEP, Y, "wallA")
	_block(deck, Y - 0.02, Y + 0.02, "slab", Role.SHEET)
	for r: Rect2 in [Rect2(deck.position, Vector2(deck.size.x, EDGE.x)), Rect2(deck.position, Vector2(EDGE.x, deck.size.y)),
			Rect2(deck.end.x - EDGE.x, deck.position.y, EDGE.x, deck.size.y),
			Rect2(deck.position.x, deck.end.y - EDGE.x, RooftopPlan.GAP.x - deck.position.x, EDGE.x),
			Rect2(RooftopPlan.GAP.y, deck.end.y - EDGE.x, deck.end.x - RooftopPlan.GAP.y, EDGE.x)]:
		_block(r, Y, Y + EDGE.y, "wallC")
	var foot := Vector3(RooftopPlan.ABOARD.x, Y + 0.05, 6.5)
	for side: float in [-0.25, 0.0, 0.25]:
		tube(foot + Vector3(side, 0, 0), RooftopPlan.ABOARD + Vector3(side, 0, 0), 0.07, 0.07, "wood", Role.WOOD)

const FLOOR := Y + 0.02

func _floor() -> void:
	for i in 3:
		var aside := i * 0.34
		HomeProps.floor_band(self, FLOOR + 0.006, PackedVector2Array([Vector2(3.06 + aside, 6.98), Vector2(3.06 + aside, 6.3), Vector2(4.75 + aside, 5.0),
			Vector2(4.75 + aside, 0.0 - aside), Vector2(4.1 + aside * 0.3, -0.85 - aside), Vector2(-2.9, -0.85 - aside)]), 0.3, WardPeriod.STRIPES[i])
	var r := WardRng.new(12)
	for i in 34:  # Where feet and weather have had the paint
		var t := r.next()
		var on := Vector2(4.5 - t * 7.4, -0.8 - r.next() * 0.8) if i % 3 else Vector2(4.65 + r.next() * 0.9, 5.2 - t * 5.4)
		if i > 26:
			on = Vector2(-2.9 + r.next() * 1.1, -0.8 - r.next() * 0.9)
		HomeProps.blot(self, Vector3(on.x, FLOOR + 0.01, on.y), Vector2(0.08 + r.next() * 0.24, 0.05 + r.next() * 0.13), "slab", i, Role.SHEET, 0.5)
	push(7.9, FLOOR + 0.006, 1.4, 0, -PI / 2.0)
	_worn_mark(1.55)
	pop()
	for i in 13:
		var a := r.next() * TAU
		var out := 0.5 + r.next() * 1.1
		HomeProps.blot(self, Vector3(7.9 + cos(a) * out, FLOOR + 0.024, 1.4 + sin(a) * out), Vector2(0.1 + r.next() * 0.25, 0.06 + r.next() * 0.14), "slab", 60 + i, Role.SHEET, 0.5)
	for patch: Array in [[Rect2(8.9, 2.6, 1.5, 1.1), "c9b48c"], [Rect2(1.5, -2.6, 1.7, 1.0), "c4ae84"], [Rect2(-10.2, 0.2, 1.3, 1.2), "c9b48c"], [Rect2(4.5, 3.2, 1.3, 0.6), "c4ae84"]]:
		_block(patch[0], FLOOR, FLOOR + 0.02, patch[1], Role.SHEET)
	HomeProps.drain(self, Vector3(-7.4, FLOOR, 1.7))
	HomeProps.drain(self, Vector3(9.9, FLOOR, -1.6))
	HomeProps.puddle(self, Vector3(-7.0, FLOOR + 0.004, 2.0), Vector2(1.0, 0.42), 4)
	HomeProps.puddle(self, Vector3(9.6, FLOOR + 0.004, -0.7), Vector2(0.6, 0.45), 7)

# The low sun over a wave, painted on the slab long ago
func _worn_mark(size: float) -> void:
	var rim := PackedVector2Array()
	var sun := PackedVector2Array()
	var wave := PackedVector2Array()
	for i in 25:
		rim.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * size)
	for i in 13:
		var a := PI * i / 12.0
		sun.append(Vector2(cos(a), sin(a)) * size * 0.25)
		wave.append(Vector2((i / 6.0 - 1.0) * size * 0.74, -size * 0.34 + sin(i * TAU / 6.0) * size * 0.09))
	WardPeriod.ribbon(self, rim, 0.12, "a98560", 0.0, 0.0, Role.SHEET)
	WardPeriod.ribbon(self, sun, size * 0.5, "b9744a", 0.004, 0.0, Role.SHEET)
	WardPeriod.ribbon(self, wave, size * 0.13, "7d8268", 0.004, 0.0, Role.SHEET)

const WALL_TOP := Y + 0.6

func _edges() -> void:
	push(1.85, Y + 0.3, 6.62, PI)
	HomeProps.lifebuoy(self, Vector3(0, 0.05, 0.02), 0.26)
	pop()
	HomeProps.rope_coil(self, Vector3(0.9, WALL_TOP, 6.85), 0.14, 2)
	HomeProps.net_drape(self, Vector3(-1.6, WALL_TOP + 0.02, 6.68), 1.8, 0.5)
	HomeProps.barrel(self, Vector3(10.42, Y, 5.85), 0.24, 0.8, "sheet1", true)
	HomeProps.crate(self, Vector3(10.45, Y, 6.42), Vector3(0.45, 0.42, 0.45), "wood", 0.08)
	for x: float in [-7.5, -4.5, -1.5, 6.5, 9.0]:  # Fenders
		HomeProps.tyre(self, Vector3(x, Y - 0.35, 7.12))
		tube(Vector3(x, WALL_TOP, 7.02), Vector3(x, Y - 0.05, 7.12), 0.02, 0.02, "rope", Role.CABLE)
	HomeProps.gull(self, Vector3(8.4, WALL_TOP, 6.85), 2.6)
	HomeProps.gull(self, Vector3(-10.85, WALL_TOP, -0.6), 1.9)
	HomeProps.boots(self, Vector3(9.5, WALL_TOP, 6.85), 2.9, "tarp1")
	for spot: Array in [[-1.5, 0.34], [-0.95, 0.26], [0.1, 0.38], [0.75, 0.3], [1.25, 0.24], [3.3, 0.36], [3.9, 0.28]]:
		pot(Vector3(10.85, WALL_TOP, spot[0]), spot[1], roundi(spot[0] * 10) + 60)
	for jar: Array in [[0.55, 0.06], [0.74, 0.042], [1.75, 0.05]]:
		HomeProps.jar(self, Vector3(-10.85, WALL_TOP, jar[0]), jar[1], 0.2)

func _walls() -> void:
	_climbing_stripes()
	# Rui's
	push(RooftopPlan.RUIS_BAR.x, Y, RooftopPlan.RUIS_BAR.z)
	tube(Vector3(-2.7, 2.62, -0.55), Vector3(2.7, 2.62, -0.55), 0.022, 0.022, "steel")
	for i: int in [0, 1, 4, 7, 8, 13, 14, 16, 17, 21]:
		var at := Vector3(-2.55 + i * 0.243, 2.6, -0.55)
		if absf(absf(at.x) - 1.5) < 0.22:
			continue
		match i % 6:
			0, 3:
				tube(at + Vector3(0, 0.02, -0.03), at + Vector3(0, 0.02, 0.03), 0.012, 0.012, "steel")
				HomeProps.chillies(self, at, 0.42)
			1:
				HomeProps.pan(self, at, 0.12, "nboard")
			2, 5:
				HomeProps.dried_fish(self, at, 0.3, "cloth1" if i % 2 else "tarp3")
			4:
				HomeProps.ladle(self, at, 0.32)
	HomeProps.picture_menu(self, Vector3(0, 2.47, -2.17), 4)
	pillar(Vector3(0.1, 1.1, -0.3), 0.055, 0.055, 0.14, "cloth4", Role.TANK, {"sides": 8, "exact": true})  # Chopsticks
	for i in 5:
		tube(Vector3(0.1, 1.15, -0.3), Vector3(0.1 + 0.03 * cos(i * 1.3), 1.38, -0.3 + 0.03 * sin(i * 1.3)), 0.006, 0.006, "wood", Role.WOOD)
	for x: float in [-2.05, -1.8]:
		HomeProps.cup(self, Vector3(x, 1.1, -0.2), "sheet1" if x < -2 else "sheet2")
	pop()
	# Hex's
	push(RooftopPlan.HEXS_BAR.x, Y, RooftopPlan.HEXS_BAR.z)
	HomeProps.drawers(self, Vector3(0, 0.1, 0.105), 12, 4, Vector2(0.37, 0.22))
	HomeProps.stripped_set(self, Vector3(-0.95, 1.1, -0.25), 0.5)
	for i in 3:  # Hoses, on pegs along the back wall
		var peg := Vector3(-1.5 + i * 0.42, 2.45, -2.18)
		tube(peg, peg + Vector3(0, 0, 0.14), 0.02, 0.02, "steel")
		HomeProps.ring(self, peg - Vector3(0, 0.13, -0.08), 0.15, 0.03, ["cloth4", "cable", "cloth2"][i], true)
	pop()
	push(RooftopPlan.HEXS_BAR.x - RooftopPlan.HEXS_WIDE / 2.0, Y, RooftopPlan.HEXS_BAR.z - 1.2, -PI / 2.0)
	HomeProps.pegboard(self, Vector3(0, 1.55, 0.02), Vector2(1.7, 1.0))
	pop()
	# Pipes and meters on the lift house
	push(RooftopPlan.LIFT_HOUSE.position.x, Y, -5.75, -PI / 2.0)
	for i in 3:
		tube(Vector3(-0.45 + i * 0.16, 0, 0.06), Vector3(-0.45 + i * 0.16, 2.8, 0.06), 0.05, 0.05, ["rust", "sheet3", "tank"][i], Role.METAL, EXACT)
	_block(Rect2(0.1, 0.0, 0.4, 0.12), 1.2, 1.75, "sheet1", Role.TANK)
	tube(Vector3(0.3, 1.52, 0.12), Vector3(0.3, 1.52, 0.15), 0.12, 0.12, "frame", Role.TANK, {"sides": 12, "exact": true})
	pop()

const STAIR_SIDE := -3.585

# Three bands that climb the side of the stairs with you
func _climbing_stripes() -> void:
	push(0, Y, STAIR_SIDE)
	for i in 3:
		var y := 2.4 - i * 0.34
		WardPeriod.ribbon(self, PackedVector2Array([Vector2(1.95 - i * 0.44, 0.03), Vector2(-1.3, y), Vector2(-1.7, y)]), 0.25, WardPeriod.STRIPES[i], 0.0, 0.0, Role.WOOD)
	pop()

# --- The penthouse, with the garden on it ---

func _garden() -> void:
	var g := RooftopPlan.GARDEN
	_block(RooftopPlan.PENTHOUSE, Y, UP - 0.2, "wallB")
	_block(g, UP - 0.2, UP, "slab")
	_stairs()
	var a := Vector3(g.position.x, UP, g.position.y)
	var b := Vector3(g.end.x, UP, g.position.y)
	var c := Vector3(g.end.x, UP, g.end.y)
	var d := Vector3(g.position.x, UP, g.end.y)
	var stair := RooftopPlan.stair_rect()
	_rails([Vector3(b.x, UP, stair.end.y), c, d, a, b, Vector3(b.x, UP, stair.position.y)])
	_sofa(Vector3(-3.6, UP, -5.9), 0.0, "cloth4")
	_telescope(Vector3(RooftopPlan.TELESCOPE.x, UP, RooftopPlan.TELESCOPE.y), 0.2)

func _stairs() -> void:
	const STEPS := RooftopPlan.STAIR_STEPS
	var tread := (RooftopPlan.STAIR_FOOT.x - RooftopPlan.STAIR_TOP.x) / STEPS
	for i in STEPS:
		var middle := Vector2(RooftopPlan.STAIR_TOP.x + (i + 0.5) * tread, RooftopPlan.STAIR_TOP.y)
		_block(Rect2(middle.x - tread / 2.0, middle.y - RooftopPlan.STAIR_WIDE / 2.0, tread, RooftopPlan.STAIR_WIDE), Y, RooftopPlan.stair_y(middle), "wood" if i % 2 else "wood2", Role.WOOD)
	for side: float in [-1.0, 1.0]:
		var z := RooftopPlan.STAIR_TOP.y + side * RooftopPlan.STAIR_WIDE / 2.0
		_rails([Vector3(RooftopPlan.STAIR_TOP.x, UP, z), Vector3(RooftopPlan.STAIR_FOOT.x, Y, z)])

# --- The bars ---

func _rui() -> void:
	const HALF := RooftopPlan.RUIS_WIDE / 2.0
	const TOP := 1.1
	_bar(RooftopPlan.RUIS_BAR, RooftopPlan.RUIS_WIDE, "tarp2", ["cloth4", "sheet1", "cloth2", "cloth4", "leaf2"])
	for stool in RooftopPlan.stools(RooftopPlan.RUIS_BAR, RooftopPlan.RUIS_WIDE):
		HomeProps.pouffe(self, Vector3(stool.x, Y, stool.y), 0.7, "cloth2")
	push(RooftopPlan.RUIS_BAR.x, Y, RooftopPlan.RUIS_BAR.z)
	WardPeriod.stripes(self, Vector3(0, 0.78, 0.12), RooftopPlan.RUIS_WIDE - 0.1, 0.16)
	WardPeriod.tin_stack(self, Vector3(-HALF + 0.5, TOP, -0.3), 3, ["cloth2", "cloth4", "sheet1"])
	WardPeriod.bowls(self, Vector3(-1.1, TOP, -0.25), 5)
	WardPeriod.bowls(self, Vector3(-1.42, TOP, -0.3), 3)
	WardPeriod.tub(self, Vector3(1.0, TOP, -0.3), 0.12, "sheet1")
	WardPeriod.tub(self, Vector3(1.32, TOP, -0.28), 0.1, "cloth2")
	WardPeriod.telly(self, Vector3(HALF - 0.6, TOP, -0.3), 0.42)
	for x: float in [-1.0, 1.0]:  # The pots she cooks in
		pillar(Vector3(x * 0.95, 0.92, -1.75), 0.26, 0.28, 0.34, "steel", Role.METAL, {"sides": 12, "exact": true})
		_block(Rect2(x * 0.95 - 0.42, -2.1, 0.84, 0.66), 0.0, 0.92, "frame", Role.TANK)
	_block(Rect2(-1.2, 1.5, 2.4, 0.08), 2.2, 2.74, "nboard")  # Low, to keep the view over it
	_board_back(Rect2(-1.2, 2.2, 2.4, 0.54), 1.5)
	neon_text("SOUP", Vector3(-0.9, 2.27, 1.66), 0.38, "nred", {"comes_on": 0.1})
	pop()
	var box_at := RooftopPlan.JUKEBOX
	WardPeriod.jukebox(self, Vector3(box_at.get_center().x, Y, box_at.position.y), box_at.size.x, 0.42)

# Battens behind a sign. face: its width and height, z: its back
func _board_back(face: Rect2, z: float) -> void:
	for y: float in [face.position.y + 0.08, face.end.y - 0.08]:
		box(Vector3(face.get_center().x, y, z - 0.02), Vector3(face.size.x, 0.09, 0.04), "wood", Role.WOOD, EXACT)
	for i in 4:
		box(Vector3(face.position.x + 0.1 + i * (face.size.x - 0.2) / 3.0, face.get_center().y, z - 0.045), Vector3(0.09, face.size.y, 0.04), "wood2", Role.WOOD, EXACT)

func _hex() -> void:
	const HALF := RooftopPlan.HEXS_WIDE / 2.0
	_bar(RooftopPlan.HEXS_BAR, RooftopPlan.HEXS_WIDE, "tarp1", [])
	push(RooftopPlan.HEXS_BAR.x, Y, RooftopPlan.HEXS_BAR.z)
	WardPeriod.crt_wall(self, Vector3(0, 0, -1.95), 7, 1.0, 0.52, [
		[["sheet2", "wave"], ["cabin", "dead"], ["sheet1", "plain", "namber"], ["tank", "wave", "npink"], ["cabin", "bars"], ["sheet2", "dead"], ["tank", "wave"]],
		[["tank", "bars"], ["sheet2", "wave", "namber"], ["cabin", "mark"], ["sheet1", "dead"], ["tank", "wave"], ["cabin", "plain"], ["sheet2", "wave", "npink"]],
	])
	WardPeriod.crt(self, Vector3(-HALF + 0.5, 1.1, -0.3), 0.42, "cabin", "wave", "npink")
	WardPeriod.tin_stack(self, Vector3(HALF - 0.5, 1.1, -0.3), 2, ["steel", "rust", "frame"])
	tube(Vector3(0.75, 1.13, -0.25), Vector3(1.15, 1.13, -0.4), 0.025, 0.04, "steel")
	pillar(Vector3(HALF - 1.0, 1.1, -0.35), 0.13, 0.13, 0.07, "cable", Role.METAL, {"sides": 12, "exact": true})
	_block(Rect2(-1.66, 1.44, 3.32, 0.08), 2.95, 3.8, "nboard")
	_board_back(Rect2(-1.66, 2.95, 3.32, 0.85), 1.44)
	neon_text("TOOLS", Vector3(-1.29, 3.05, 1.6), 0.62, "njade", {"comes_on": 0.1, "failing": [3]})
	pop()
	_block(RooftopPlan.LIFT_HOUSE, Y, Y + RooftopPlan.LIFT_HOUSE_HIGH, "wallC")
	push(7.6, Y + RooftopPlan.LIFT_HOUSE_HIGH, -5.25)  # Its pipe runs down the front
	_roof_tank(Vector3(0, 0, -0.45), 1.5, WardRng.new(4))
	pop()

# on_the_shelves: paints for the tins there, or none for no shelves
func _bar(at: Vector3, wide: float, cover: String, on_the_shelves: Array) -> void:
	const DEEP_IN := RooftopPlan.BAR_DEEP
	push(at.x, at.y, at.z)
	_block(Rect2(-wide / 2.0, -DEEP_IN, wide, 0.2), 0, 2.7, "wood", Role.WOOD)
	for i in roundi(wide / 0.4):
		box(Vector3(-wide / 2.0 + (i + 0.5) * 0.4, 1.35, -DEEP_IN + 0.21), Vector3(0.03, 2.7, 0.03), "wood2", Role.WOOD, EXACT)
	for x: float in [-wide / 2.0, wide / 2.0 - 0.2]:
		_block(Rect2(x, -DEEP_IN, 0.2, DEEP_IN - 0.2), 0, 2.7, "wood2", Role.WOOD)
	_block(Rect2(-wide / 2.0, -0.5, wide, 0.6), 0, 1.02, "wood", Role.WOOD)
	_block(Rect2(-wide / 2.0 - 0.08, -0.55, wide + 0.16, 0.75), 1.02, 1.1, "frame", Role.WOOD)
	if not on_the_shelves.is_empty():
		for shelf in 2:
			var high := 1.42 + shelf * 0.5
			_block(Rect2(-wide / 2.0 + 0.3, -2.2, wide - 0.6, 0.28), high, high + 0.04, "wood2", Role.WOOD)
			for i in roundi((wide - 0.9) / 0.24):
				if rng.next() < 0.78:
					WardPeriod.tin(self, Vector3(-wide / 2.0 + 0.5 + i * 0.24, high + 0.04, -2.06), 0.07 + rng.next() * 0.03, 0.15 + rng.next() * 0.14, on_the_shelves[i % on_the_shelves.size()])
	box(Vector3(0, 2.86, -0.4), Vector3(wide + 0.6, 0.12, 4.2), cover, Role.SHEET, {"turn_x": 0.05})
	for x: float in [-wide / 4.0, wide / 4.0]:
		WardPeriod.globe(self, Vector3(x, 2.05, -0.5), 0.15, 2.75, "lamp", 1.2)
	pop()

# --- Under the canvas ---

func _middle() -> void:
	const TALL: Array[float] = [3.6, 4.0, 3.6, 3.3, 3.3, 3.3]
	var tops: Array[Vector3] = []
	for i in RooftopPlan.POSTS.size():
		var p := RooftopPlan.POSTS[i]
		pillar(Vector3(p.x, Y, p.y), 0.08, 0.07, TALL[i], "wood2", Role.WOOD)
		tops.append(Vector3(p.x, Y + TALL[i] - 0.1, p.y))
	var c := RooftopPlan.CANVAS
	box(Vector3(c.get_center().x, RooftopPlan.CANVAS_Y - 0.02, c.get_center().y), Vector3(c.size.x, 0.08, c.size.y), "tarp2", Role.SHEET, {"turn_x": 0.06})
	for i in 4:
		_bulbs(tops[i] - Vector3(0, 0.25, 0), tops[(i + 1) % 4] - Vector3(0, 0.25, 0), 7, 0.3)
	_bulbs(tops[0], tops[4], 6, 0.4)
	_bulbs(tops[2], tops[5], 6, 0.4)
	var boards := RooftopPlan.BOARDS
	for i in roundi(boards.size.y / 0.46):
		_block(Rect2(boards.position.x, boards.position.y + i * 0.46, boards.size.x, 0.43), Y, Y + 0.035, "wood" if rng.next() < 0.6 else "wood2", Role.WOOD)
	for i in 3:
		_block(Rect2(-2.6, 2.2, 5.0, 2.9).grow(-0.25 * i), Y + 0.036 + 0.012 * i, Y + 0.036 + 0.012 * (i + 1), ["cloth2", "cloth4", "cloth1"][i], Role.SHEET)
	_sofa(Vector3(-0.2, Y, 1.9), 0.0, "cloth2")
	_sofa(Vector3(-2.7, Y, 3.7), PI / 2.0, "cloth5")
	for table in RooftopPlan.TABLES:
		_table(table)

func _bulbs(a: Vector3, b: Vector3, count: int, sag: float) -> void:
	cable(a, b, sag, 0.018, "cable", 12)
	for i in count:
		lamp(along_cable(a, b, sag, (i + 0.5) / count) - Vector3(0, 0.13, 0), 0.09, BULBS[i % BULBS.size()], 0.4)

func _sofa(at: Vector3, turn: float, paint: String) -> void:
	push(at.x, at.y, at.z, turn)
	HomeProps.sofa(self, paint, CUSHIONS[paint], "sheet2" if paint == "cloth5" else "")
	pop()

func _table(at: Vector2) -> void:
	HomeProps.round_table(self, Vector3(at.x, Y, at.y))
	var seat := 0
	for stool in RooftopPlan.table_stools(at):
		HomeProps.pouffe(self, Vector3(stool.x, Y, stool.y), 0.45, ["cloth4", "cloth2", "sheet1"][seat])
		seat += 1
	var top := Vector3(at.x, Y + 0.75, at.y)
	if at.x > 0:  # A hand of cards, left where it was
		for hand in 3:
			for i in 3:
				var a := hand * 2.1
				HomeProps.card(self, top + Vector3(cos(a) * 0.36 - sin(a) * (i - 1) * 0.07, i * 0.004, sin(a) * 0.36 + cos(a) * (i - 1) * 0.07), -a + PI / 2.0 + (i - 1) * 0.2, "cloth1" if hand == 0 else "cloth2")
			HomeProps.cup(self, top + Vector3(cos(hand * 2.1 + 0.7) * 0.42, 0, sin(hand * 2.1 + 0.7) * 0.42), ["sheet1", "cloth4", "sheet2"][hand])
		for i in 4:
			HomeProps.card(self, top + Vector3(0.03 * i - 0.05, i * 0.005, 0.02 * i), 0.3 * i, "cloth1" if i < 3 else "cloth4")
	else:  # Supper, nearly done
		WardPeriod.bowls(self, top + Vector3(0.2, 0, 0.12), 1)
		WardPeriod.bowls(self, top + Vector3(-0.24, 0, 0.2), 2)
		HomeProps.jar(self, top + Vector3(0, 0, -0.1))
		HomeProps.cup(self, top + Vector3(-0.1, 0, -0.34), "sheet2")
		HomeProps.cup(self, top + Vector3(0.36, 0, -0.14), "sheet1")

func _telescope(at: Vector3, turn: float) -> void:
	push(at.x, at.y, at.z, turn)
	for t in 3:
		tube(Vector3(0, 1.15, 0), Vector3(cos(t * 2.1) * 0.4, 0, sin(t * 2.1) * 0.4), 0.03, 0.03, "wood2", Role.WOOD)
	tube(Vector3(0, 1.1, -0.35), Vector3(0, 1.4, 0.65), 0.06, 0.09, "cloth4")
	pop()

# A planter with a painted band and soil in it
func _planter(r: Rect2, y: float, paint: String) -> void:
	_block(r, y, y + 0.42, "wood2", Role.WOOD)
	_block(r.grow(0.015), y + 0.13, y + 0.27, paint, Role.WOOD)
	_block(r.grow(-0.07), y + 0.4, y + 0.44, "4a3226", Role.SHEET)

func _green() -> void:
	var west := RooftopPlan.GARDEN_BEDS[0]
	var north := RooftopPlan.GARDEN_BEDS[1]
	var sea := RooftopPlan.BEDS[0]
	var side := RooftopPlan.BEDS[1]
	for bed: Array in [[west, UP, "cloth4"], [north, UP, "sheet2"], [sea, Y, "cloth4"], [side, Y, "sheet2"]]:
		_planter(bed[0], bed[1], bed[2])
	const SOIL := 0.44
	for i in 6:
		HomeProps.tomato(self, Vector3(-9.35, UP + SOIL, -6.1 + i * 0.48), 0.95 + 0.1 * (i % 2), i)
	tube(Vector3(-9.35, UP + SOIL + 1.05, -6.3), Vector3(-9.35, UP + SOIL + 1.05, -3.1), 0.014, 0.014, "wood", Role.WOOD)
	for i in 6:
		HomeProps.cabbage(self, Vector3(-8.05 + i * 0.5, UP + SOIL - 0.04, -5.85), 0.17, "7f9a5a" if i % 3 else "8a4a5e", i)
	for i in 5:
		plant(Vector3(-8.1 + i * 0.52, UP + SOIL - 0.05, -6.22), 0.42, 30 + i)
	HomeProps.blades(self, Vector3(-9.35, UP + SOIL, -3.25), 0.5, 7, "leaf2", 3)
	_block(Rect2(5.5, 5.5, 1.7, 0.7), Y + 0.42, Y + 0.62, "wood", Role.WOOD)  # A cold frame
	box(Vector3(6.35, Y + 0.67, 5.85), Vector3(1.66, 0.03, 0.72), "a9b8a4", Role.TANK, {"turn_x": 0.12, "exact": true})
	for x: float in [5.53, 6.35, 7.17]:
		box(Vector3(x, Y + 0.68, 5.85), Vector3(0.05, 0.05, 0.74), "cloth1", Role.WOOD, {"turn_x": 0.12, "exact": true})
	for i in 5:
		HomeProps.tomato(self, Vector3(7.6 + i * 0.52, Y + SOIL, 5.85), 0.75 + 0.1 * (i % 2), 10 + i)
	for i in 9:
		var at := Vector3(-9.95, Y + SOIL - 0.03, 2.3 + i * 0.43)
		match i % 3:
			0:
				HomeProps.blades(self, at, 0.55, 8, "leaf2", i)
			1:
				HomeProps.cabbage(self, at, 0.17, "7f9a5a", i)
			2:
				plant(at, 0.42, 90 + i)
	for i in 3:
		HomeProps.tin_pot(self, Vector3(-2.02, UP, -6.35 + i * 0.27), 0.2 + 0.03 * (i % 2), ["cloth2", "cloth4", "sheet1"][i], 80 + i)
	HomeProps.watering_can(self, Vector3(-5.05, UP + 0.42, -6.1), 0.5)
	HomeProps.vine(self, [Vector3(-2.75, UP + 0.05, -2.62), Vector3(-1.95, UP + 0.05, -2.62), Vector3(-1.98, UP - 0.75, -2.68)] as Array[Vector3], 0.14, 8, "npink")
	HomeProps.vine(self, [Vector3(-2.35, UP, -2.66), Vector3(-2.2, Y + 1.6, -2.7)] as Array[Vector3], 0.13, 9, "npink")

func _overhead() -> void:
	var c := RooftopPlan.CANVAS
	push(c.get_center().x, RooftopPlan.CANVAS_Y - 0.02, c.get_center().y, 0, 0.06)
	for patch: Array in [[Rect2(-3.2, -1.5, 1.3, 1.1), "cloth4"], [Rect2(0.7, 0.2, 1.6, 1.2), "sheet2"], [Rect2(-1.0, 0.5, 0.8, 0.9), "tarp3"], [Rect2(2.3, -1.7, 1.0, 0.8), "cloth2"]]:
		_block(patch[0], -0.05, 0.05, patch[1], Role.SHEET)
	for z: float in [-c.size.y / 2.0, c.size.y / 2.0]:  # A hem that stirs
		for i in 10:
			cloth(Vector3(-c.size.x / 2.0 + (i + 0.5) * c.size.x / 10.0, 0.0, z), c.size.x / 10.0, 0.3, "cloth1" if i % 2 else "tarp2", {"sway": 0.8})
	pop()
	washing(Vector3(9.4, Y + 5.1, -5.6), Vector3(15.5, 8.6, -12.0), 0.4, 7, 21)
	HomeProps.aerial(self, Vector3(9.4, Y + RooftopPlan.LIFT_HOUSE_HIGH, -5.6), 2.4, 0.6)
	HomeProps.aerial(self, Vector3(5.7, Y + RooftopPlan.LIFT_HOUSE_HIGH, -5.9), 1.7, -0.4)
	HomeProps.windsock(self, Vector3(-10.6, Y + 3.5, 6.4))
	tube(Vector3(-10.6, Y + 3.2, 6.4), Vector3(-10.6, Y + 3.6, 6.4), 0.03, 0.03, "steel")

# --- Round about ---

func _neighbours() -> void:
	const LIT := 0.8
	_house(RooftopPlan.NEIGHBOURS[0], "wallC", 21, 1, {"tanks": [[3, -3, 1.6]], "masts": [[9, -1, 5]]}, LIT)
	_house(RooftopPlan.NEIGHBOURS[1], "wallB", 60, 3, {"trees": [[2, -2, 1.7], [9, -3, 1.5]]}, LIT)
	walkway(Vector3(-11, Y, -5.6), Vector3(-15, 2.6, -9.5), 1.2, 5, {"sag": 0.2})
	washing(Vector3(-15, 8.4, -10), Vector3(-9.6, 4.9, -6.2), 0.6, 7, 7)
	_bulbs(Vector3(-15, 7.6, -7.4), Vector3(-10.6, Y + 3.2, 6.4), 12, 1.0)
	_bulbs(Vector3(15.5, 6.8, -10.2), Vector3(10.6, Y + 3.2, 6.4), 13, 1.0)

# faces_us: the side with only windows on its lower floors, so nothing sticks out over the roof
func _house(size: AABB, paint: String, seed_value: int, faces_us: int, on_top: Dictionary, lit: float) -> void:
	push(size.position.x, 0, size.end.z)
	box(Vector3(size.size.x / 2.0, size.get_center().y, -size.size.z / 2.0), size.size, paint, Role.WALL, EXACT)
	for side in 4:
		var plain := {}
		if side == faces_us:
			for k: int in [1, 2]:
				for i in 8:
					plain["%d,%d" % [k, i]] = "win"
		_on_side(size.size, side, func(wide: float) -> void:
			facade(wide, -2, floori((size.end.y - 0.6) / STOREY), seed_value + side, plain, {"glow": lit}))
	roof(size.size.x, size.size.z, size.end.y, seed_value, on_top)
	pop()

func _on_side(size: Vector3, side: int, draw: Callable) -> void:
	var from: Vector3 = [Vector3.ZERO, Vector3(size.x, 0, 0), Vector3(size.x, 0, -size.z), Vector3(0, 0, -size.z)][side]
	push(from.x, 0, from.z, side * PI / 2.0)
	draw.call(size.x if side % 2 == 0 else size.z)
	pop()

func _drowned_ward() -> void:
	SunkenSea.build(self)
