class_name HomeKit
extends WardKit
# Draws the rough Home from HomePlan: towers with the ward's own fronts, plain shapes for everything new

const BULBS := ["namber", "ncream", "namber", "nred"]
const STAIR_STEPS := 10
const DEEP := -16.0
const RAIL_HIGH := 1.02
const NICHE := 1.8  # How deep the kitchen and the workshop are

var plan: HomePlan

func _init(home: HomePlan) -> void:
	super(1974)
	plan = home

func build() -> void:
	for building in plan.buildings():
		var corner := plan.corner_of(building)
		push(corner.x, 0, corner.y, building.turn)
		begin_part("building_" + building.id)
		push(0, 0, 0, 0, 0, building.get("lean", 0.0))
		for i: int in building.tiers.size():
			_tier(building, i)
		pop()
		end_part()
		pop()
	_bridge()
	push(WardPlan.CORNER_A.x, 0, WardPlan.CORNER_A.y, -WardPlan.TURN_A)
	begin_part("deck")
	_deck()
	end_part()
	begin_part("kitchen")
	_kitchen()
	_stairs()
	end_part()
	begin_part("deck_things")
	_things()
	_bulbs()
	end_part()
	pop()

# --- Buildings ---

func _tier(building: Dictionary, i: int) -> void:
	var r: Rect2 = building.tiers[i][0]
	var top: float = building.tiers[i][1]
	var bottom: float = DEEP if i == 0 else float(building.tiers[i - 1][1])
	var lived_in := building in HomePlan.LIVED_IN
	var paint: String = {"tall": "wallA", "stepped": "wallB", "wide": "wallC", "leaning": "tarp3"}.get(building.id, "slab")
	push(r.position.x, 0, -r.position.y)
	box(Vector3(r.size.x / 2.0, (top + bottom) / 2.0, -r.size.y / 2.0), Vector3(r.size.x, top - bottom, r.size.y), paint, Role.WALL, EXACT)
	var seed_value: int = hash(building.id) % 500 + i * 40
	var lowest := maxi(-3, floori(bottom / STOREY) + 1) if i > 0 else -3
	var highest := floori((top - 0.6) / STOREY)
	for side in 4:
		var wide := r.size.x if side % 2 == 0 else r.size.y
		var starts: Vector3 = [Vector3.ZERO, Vector3(r.size.x, 0, 0), Vector3(r.size.x, 0, -r.size.y), Vector3(0, 0, -r.size.y)][side]
		push(starts.x, 0, starts.z, side * PI / 2.0)
		if lived_in:
			facade(wide, lowest, highest, seed_value + side, _over_the_terrace() if building.id == "tall" and side == 0 else {})
		else:
			_dead_front(wide, highest, seed_value + side)
		pop()
	if building.get("hut", false):
		box(Vector3(3.0, top + 1.2, -3.0), Vector3(3.2, 2.4, 2.8), "wallC", Role.WALL, EXACT)
		_roof_tank(Vector3(8.8, top, -4.5), 1.4, WardRng.new(seed_value))
	elif lived_in:
		roof(r.size.x, r.size.y, top, seed_value, _on_the_roof(building.id, i))
	pop()

# Nothing sticks out of the tower where you walk
func _over_the_terrace() -> Dictionary:
	var bays := {}
	for k in range(1, 4):
		for i in 3:
			bays["%d,%d" % [k, i]] = "win"
	return bays

func _on_the_roof(id: String, tier: int) -> Dictionary:
	match [id, tier]:
		["tall", 0]:
			return {"tanks": [[3, -3, 1.6], [12.4, -2.6, 1.3]], "masts": [[9.8, -1, 5]]}
		["stepped", 0]:
			return {"trees": [[2, -1.6, 1.7], [13.6, -1.8, 1.5], [2, -9, 1.6]]}
		["stepped", 1]:
			return {"tanks": [[5.6, -4.6, 1.5]], "masts": [[1.2, -1.2, 4]]}
		["wide", 0]:
			return {"solar": [[4, -3, 5]], "huts": [[13.5, -5, 3.0, 2.4, "sheet1"]], "trees": [[2, -9, 1.5]]}
	return {}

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

func _bridge() -> void:
	begin_part("bridge")
	var a := WardPlan.main_bridge_start()
	var b := WardPlan.main_bridge_end() + Vector3(plan.layout.spread, 0, 0)
	walkway(a, b, 1.35, 5, {"sag": 0.28, "truss": true})
	washing(a + Vector3(0, 4.4, -2.0), b + Vector3(0, 1.9, -3.0), 0.5, 8, 7)
	end_part()

# --- The deck ---

func _deck() -> void:
	const PLANK := 0.5
	var y := HomePlan.DECK_Y
	for r in HomePlan.DECK:
		for i in roundi(r.size.x / PLANK):
			box(Vector3(r.position.x + (i + 0.5) * PLANK, y - 0.06, r.get_center().y), Vector3(PLANK * 0.94, 0.12, r.size.y), "wood" if rng.next() < 0.6 else "wood2", Role.WOOD, EXACT)
		box(Vector3(r.get_center().x, y - 0.24, r.get_center().y), Vector3(r.size.x, 0.22, r.size.y) - Vector3(0.1, 0, 0.1), "wood2", Role.WOOD, EXACT)
	for p: Vector2 in [Vector2(0.3, 8.7), Vector2(5, 8.8), Vector2(9.7, 8.7), Vector2(9.7, 4.5), Vector2(8.8, -8.4), Vector2(8.8, -3)]:
		pillar(Vector3(p.x, -9, p.y), 0.16, 0.15, 9.4, "wood2", Role.WOOD)
	for run: Array in [
		[Vector2(10, 0), Vector2(10, 9)], [Vector2(0, 9), Vector2(4.6, 9)], [Vector2(6.8, 9), Vector2(10, 9)], [Vector2(0, 0), Vector2(0, 9), 4.2],
		[Vector2(9, 0), Vector2(10, 0)], [Vector2(9, -8.7), Vector2(9, 0)], [Vector2(7, -8.7), Vector2(9, -8.7)]]:
		var from: Vector2 = run[0]
		if run.size() > 2:
			from.y = run[2]
		_rail(Vector3(from.x, y, from.y), Vector3(run[1].x, y, run[1].y))
	var up := plan.terrace_y()
	for run: Array in [[Vector2(6, -6.5), Vector2(6, 0)], [Vector2(2.2, 0), Vector2(6, 0)], [Vector2(0, -8.7), Vector2(3, -8.7)]]:
		_rail(Vector3(run[0].x, up, run[0].y), Vector3(run[1].x, up, run[1].y))

func _rail(a: Vector3, b: Vector3) -> void:
	var posts := maxi(1, roundi(a.distance_to(b) / 1.6))
	for i in posts + 1:
		box(a.lerp(b, float(i) / posts) + Vector3(0, RAIL_HIGH / 2.0, 0), Vector3(0.08, RAIL_HIGH, 0.08), "wood2", Role.METAL)
	for high: float in [0.52, RAIL_HIGH]:
		tube(a + Vector3(0, high, 0), b + Vector3(0, high, 0), 0.035, 0.035, "steel")

# The block with the terrace on top: solid but for two niches, Rui's facing the water and Hex's facing the canal
func _kitchen() -> void:
	var up := plan.terrace_y()
	for r: Rect2 in [Rect2(0, -6.5, 6.0 - NICHE, 6.5 - NICHE), Rect2(6.0 - NICHE, -6.5, NICHE, 1.4), Rect2(6.0 - NICHE, -2.0, NICHE, 0.2),
			Rect2(0, -NICHE, 2.3, NICHE), Rect2(5.8, -NICHE, 0.2, NICHE), Rect2(0, -8.7, 3, 2.2)]:
		_solid(r, 0.0, up - 0.2, "wallB")
	for r in HomePlan.TERRACE:
		_solid(r, up - 0.2, up, "slab")
	var bar: Rect2 = HomePlan.LOW_CLUTTER.bar
	_solid(Rect2(2.3, -0.1, 3.6, 0.6), HomePlan.DECK_Y, HomePlan.DECK_Y + 1.05, "sheet2")
	_solid(Rect2(2.2, -0.15, 3.8, 0.75), HomePlan.DECK_Y + 1.05, HomePlan.DECK_Y + 1.13, "wood")
	for i in 4:
		pillar(Vector3(bar.position.x + 0.55 + i * 0.9, HomePlan.DECK_Y, 0.85), 0.07, 0.2, 0.7, "wood", Role.WOOD)
	_solid(Rect2(5.55, -4.9, 0.45, 2.7), HomePlan.DECK_Y, HomePlan.DECK_Y + 0.95, "sheet1")
	lamp(Vector3(3.2, up - 0.45, -0.8), 0.14, "lamp", 1.4)
	lamp(Vector3(5.0, up - 0.45, -0.8), 0.14, "lamp", 1.4)
	lamp(Vector3(5.2, up - 0.45, -3.6), 0.14, "lamp", 1.4)
	neon_text("SOUP", Vector3(3.3, plan.awning_y() + 0.08, HomePlan.AWNING.end.y - 0.05), 0.6, "nred", {"comes_on": 0.1})
	push(6.12, up + 0.12, -2.6, PI / 2.0)
	neon_text("TOOLS", Vector3.ZERO, 0.5, "njade", {"comes_on": 0.1})
	pop()
	var shade := HomePlan.AWNING
	box(Vector3(shade.get_center().x, plan.awning_y(), shade.get_center().y), Vector3(shade.size.x, 0.1, shade.size.y), "tarp2", Role.SHEET, {"turn_x": 0.05})
	for x: float in [shade.position.x + 0.1, shade.end.x - 0.1]:
		pillar(Vector3(x, HomePlan.DECK_Y, shade.end.y - 0.1), 0.05, 0.05, plan.awning_y() - HomePlan.DECK_Y, "wood2", Role.WOOD)

func _solid(r: Rect2, from: float, to: float, paint: String) -> void:
	box(Vector3(r.get_center().x, (from + to) / 2.0, r.get_center().y), Vector3(r.size.x, to - from, r.size.y), paint, Role.WALL, EXACT)

func _stairs() -> void:
	for stair in HomePlan.STAIRS:
		var down: Vector2 = stair.foot - stair.top
		var r: Rect2 = stair.rect
		var along_x := absf(down.x) > absf(down.y)
		var tread := down.length() / STAIR_STEPS
		var wide := r.size.y if along_x else r.size.x
		for i in STAIR_STEPS:
			var middle: Vector2 = (stair.top as Vector2) + down * ((i + 0.5) / STAIR_STEPS)
			var top := plan.height_on(stair, middle)
			var size := Vector3(tread, top, wide) if along_x else Vector3(wide, top, tread)
			box(Vector3(middle.x, top / 2.0, middle.y), size, "wood" if i % 2 else "wood2", Role.WOOD, EXACT)
		var aside := down.normalized().orthogonal() * (wide / 2.0)
		for side: float in [-1.0, 1.0]:
			var a: Vector2 = stair.top + aside * side
			var b: Vector2 = stair.foot + aside * side
			_rail(Vector3(a.x, plan.terrace_y(), a.y), Vector3(b.x, HomePlan.DECK_Y, b.y))

func _things() -> void:
	var y := HomePlan.DECK_Y
	var sofa: Rect2 = HomePlan.LOW_CLUTTER.sofa
	_solid(sofa, y, y + 0.45, "cloth5")
	_solid(Rect2(sofa.position.x, sofa.end.y - 0.3, sofa.size.x, 0.3), y + 0.45, y + 0.95, "cloth5")
	_solid(HomePlan.LOW_CLUTTER.bench, y + 0.35, y + 0.45, "wood")
	_solid(HomePlan.LOW_CLUTTER.table, y + 0.68, y + 0.78, "wood")
	for p: Vector2 in [Vector2(9.2, 3.2), Vector2(9.2, 5.1), Vector2(9.8, 3.2), Vector2(9.8, 5.1)]:
		pillar(Vector3(p.x, y, p.y), 0.05, 0.05, 0.7, "wood2", Role.WOOD)
	var up := plan.terrace_y()
	_beds(HomePlan.LOW_CLUTTER.planters, y, 3)
	_beds(HomePlan.HIGH_CLUTTER.beds, up, 11)
	_solid(HomePlan.HIGH_CLUTTER.seat, up, up + 0.45, "cloth4")

func _beds(r: Rect2, y: float, seed_value: int) -> void:
	_solid(r, y, y + 0.42, "wood2")
	var along := Vector2(r.size.x, 0) if r.size.x > r.size.y else Vector2(0, r.size.y)
	var count := roundi(along.length() / 0.7)
	for i in count:
		var p := r.get_center() + along * ((i + 0.5) / count - 0.5)
		plant(Vector3(p.x, y + 0.4, p.y), 0.62, seed_value + i)

func _bulbs() -> void:
	var post := HomePlan.DECK_Y + 3.4
	for p: Vector2 in [Vector2(0.1, 8.9), Vector2(9.9, 8.9), Vector2(9.9, 0.1)]:
		pillar(Vector3(p.x, HomePlan.DECK_Y, p.y), 0.07, 0.06, 3.5, "wood2", Role.WOOD)
	for run: Array in [
		[Vector3(0.1, post, 8.9), Vector3(9.9, post, 8.9), 7], [Vector3(9.9, post, 0.1), Vector3(9.9, post, 8.9), 6],
		[Vector3(0.2, plan.terrace_y() + 2.4, 0.1), Vector3(0.1, post, 8.9), 6]]:
		cable(run[0], run[1], 0.35, 0.018, "cable", 12)
		for i: int in run[2]:
			lamp(along_cable(run[0], run[1], 0.35, (i + 0.5) / run[2]) - Vector3(0, 0.13, 0), 0.09, BULBS[i % BULBS.size()], 0.45)
