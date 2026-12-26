class_name RooftopKit
extends WardKit
# Draws RooftopPlan: the roof and its garden, the two bars, the neighbours close by and the drowned ward round it

const BULBS := ["namber", "ncream", "namber", "nred"]
const DEEP := -16.0
const RAIL_HIGH := 1.02
const Y := RooftopPlan.DECK_Y
const UP := RooftopPlan.GARDEN_Y

func _init() -> void:
	super(1974)

func build() -> void:
	for part: Array in [["roof", _roof_deck], ["garden", _garden], ["rui", _rui], ["hex", _hex], ["middle", _middle], ["neighbours", _neighbours], ["ruins", _drowned_ward]]:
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
	_block(deck, Y - 0.02, Y + 0.02, "slab")
	for r: Rect2 in [Rect2(deck.position, Vector2(deck.size.x, EDGE.x)), Rect2(deck.position, Vector2(EDGE.x, deck.size.y)),
			Rect2(deck.end.x - EDGE.x, deck.position.y, EDGE.x, deck.size.y),
			Rect2(deck.position.x, deck.end.y - EDGE.x, RooftopPlan.GAP.x - deck.position.x, EDGE.x),
			Rect2(RooftopPlan.GAP.y, deck.end.y - EDGE.x, deck.end.x - RooftopPlan.GAP.y, EDGE.x)]:
		_block(r, Y, Y + EDGE.y, "wallC")
	var foot := Vector3(RooftopPlan.ABOARD.x, Y + 0.05, 6.5)
	for side: float in [-0.25, 0.0, 0.25]:
		tube(foot + Vector3(side, 0, 0), RooftopPlan.ABOARD + Vector3(side, 0, 0), 0.07, 0.07, "wood", Role.WOOD)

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
	_beds(RooftopPlan.GARDEN_BEDS[0], UP, 3)
	_beds(RooftopPlan.GARDEN_BEDS[1], UP, 8)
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
		pillar(Vector3(stool.x, Y, stool.y), 0.07, 0.2, 0.7, "wood", Role.WOOD)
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
	neon_text("SOUP", Vector3(-0.9, 2.27, 1.66), 0.38, "nred", {"comes_on": 0.1})
	pop()
	var box_at := RooftopPlan.JUKEBOX
	WardPeriod.jukebox(self, Vector3(box_at.get_center().x, Y, box_at.position.y), box_at.size.x, 0.42)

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
	neon_text("TOOLS", Vector3(-1.29, 3.05, 1.6), 0.62, "njade", {"comes_on": 0.1})
	pop()
	_block(RooftopPlan.LIFT_HOUSE, Y, Y + RooftopPlan.LIFT_HOUSE_HIGH, "wallC")
	_roof_tank(Vector3(7.6, Y + RooftopPlan.LIFT_HOUSE_HIGH, -5.7), 1.5, WardRng.new(4))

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
	_beds(RooftopPlan.BEDS[0], Y, 5)
	_beds(RooftopPlan.BEDS[1], Y, 6)

func _bulbs(a: Vector3, b: Vector3, count: int, sag: float) -> void:
	cable(a, b, sag, 0.018, "cable", 12)
	for i in count:
		lamp(along_cable(a, b, sag, (i + 0.5) / count) - Vector3(0, 0.13, 0), 0.09, BULBS[i % BULBS.size()], 0.4)

func _sofa(at: Vector3, turn: float, paint: String) -> void:
	push(at.x, at.y, at.z, turn)
	_block(Rect2(-1.1, -0.4, 2.2, 0.85), 0.08, 0.45, paint)
	_block(Rect2(-1.1, -0.5, 2.2, 0.25), 0.45, 0.95, paint)
	for x: float in [-1.2, 0.98]:
		_block(Rect2(x, -0.5, 0.22, 0.95), 0.08, 0.65, paint)
	pop()

func _table(at: Vector2) -> void:
	pillar(Vector3(at.x, Y, at.y), 0.06, 0.06, 0.7, "wood2", Role.WOOD)
	pillar(Vector3(at.x, Y + 0.7, at.y), 0.55, 0.55, 0.06, "wood", Role.WOOD)
	for stool in RooftopPlan.table_stools(at):
		pillar(Vector3(stool.x, Y, stool.y), 0.08, 0.2, 0.45, "cloth4", Role.WOOD)

func _telescope(at: Vector3, turn: float) -> void:
	push(at.x, at.y, at.z, turn)
	for t in 3:
		tube(Vector3(0, 1.15, 0), Vector3(cos(t * 2.1) * 0.4, 0, sin(t * 2.1) * 0.4), 0.03, 0.03, "wood2", Role.WOOD)
	tube(Vector3(0, 1.1, -0.35), Vector3(0, 1.4, 0.65), 0.06, 0.09, "cloth4")
	pop()

func _beds(r: Rect2, y: float, seed_value: int) -> void:
	_block(r, y, y + 0.42, "wood2")
	var along := Vector2(r.size.x, 0) if r.size.x > r.size.y else Vector2(0, r.size.y)
	var count := roundi(along.length() / 0.7)
	for i in count:
		var p := r.get_center() + along * ((i + 0.5) / count - 0.5)
		plant(Vector3(p.x, y + 0.4, p.y), 0.62, seed_value + i)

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
	_ruin(Vector2(-56, 4), Vector2(9, 9), 19, 0.7, 0.085, 3, "tarp3")
	_ruin(Vector2(-40, 38), Vector2(13, 8), 0.8, 0.35, 0.0, 5, "slab")
	_ruin(Vector2(33, 44), Vector2(15, 9), 2.6, -0.5, 0.0, 8, "wallC")
	_ruin(Vector2(40, -34), Vector2(12, 10), 9, -0.2, 0.0, 11, "slab")
	_ruin(Vector2(-72, 52), Vector2(12, 12), 11, 0.3, -0.05, 14, "wallC")
	_ruin(Vector2(66, 66), Vector2(10, 10), 14, 0.5, 0.07, 17, "tarp3")
	_ruin(Vector2(-10, 84), Vector2(16, 9), 1.4, 0.15, 0.0, 19, "slab")
	for p: Vector3 in [Vector3(-20, 2.2, 47), Vector3(15, 3.0, 60), Vector3(27, 1.6, 27), Vector3(-31, 2.6, 22), Vector3(48, 3.4, 22)]:
		pillar(Vector3(p.x, -8, p.z), 0.5, 0.42, 8.0 + p.y, "rust", Role.METAL)
	for i in 9:  # The expressway, with a stretch gone
		if i in [3, 4]:
			continue
		var x := 74 + i * 1.2
		var z := -44.0 + i * 15.0
		box(Vector3(x, 5.6, z), Vector3(9, 0.9, 14.6), "slab", Role.WALL, EXACT)
		box(Vector3(x, -4.0, z), Vector3(2.2, 18.6, 1.8), "wallC", Role.WALL, EXACT)

func _ruin(at: Vector2, size: Vector2, top: float, turn: float, lean: float, seed_value: int, paint: String) -> void:
	push(at.x, 0, at.y, turn)
	push(0, 0, 0, 0, 0, lean)
	box(Vector3(size.x / 2.0, (top + DEEP) / 2.0, -size.y / 2.0), Vector3(size.x, top - DEEP, size.y), paint, Role.WALL, EXACT)
	for side in 4:
		_on_side(Vector3(size.x, 0, size.y), side, _dead_front.bind(floori((top - 0.6) / STOREY), seed_value + side))
	if top < 8.0:
		_roof_tank(Vector3(size.x * 0.7, top, -size.y * 0.5), 1.3, WardRng.new(seed_value))
	pop()
	pop()

# Slabs and black windows, some of them gone
func _dead_front(wide: float, highest: int, seed_value: int) -> void:
	var r := WardRng.new(seed_value)
	var bays := roundi(wide / 3.0)
	for k in range(-1, highest + 1):
		var y := k * STOREY + FIRST_FLOOR
		box(Vector3(wide / 2.0, y, 0.06), Vector3(wide, 0.22, 0.3), "slab", Role.WALL, EXACT)
		for i in bays:
			if r.next() < 0.8:
				box(Vector3((i + 0.5) * wide / bays, y + 1.5, 0.03), Vector3(1.5, 1.3, 0.1), "deep" if r.next() < 0.6 else "glass", Role.GLASS, EXACT)
