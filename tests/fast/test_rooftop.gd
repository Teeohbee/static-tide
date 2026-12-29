extends GdUnitTestSuite

const CELL := 0.2
const REACH := 2.2

var decks: RooftopDecks
var walked: Array[Vector3] = []

func before() -> void:
	decks = RooftopDecks.new()
	walked = _walk_everywhere(RooftopPlan.STARTS_AT)

func _walk_everywhere(from: Vector3) -> Array[Vector3]:
	var seen := {}
	var edge: Array[Vector3] = [from]
	var found: Array[Vector3] = []
	while not edge.is_empty():
		var here: Vector3 = edge.pop_back()
		var cell := Vector3i(((here - from) / CELL).round())
		if seen.has(cell):
			continue
		seen[cell] = true
		found.append(here)
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			decks.near_y = here.y
			var p := Vector2(here.x, here.z) + way * CELL
			if decks.can_stand(p):
				edge.append(Vector3(p.x, decks.floor_at(p), p.y))
	return found

func _closest(to: Vector3) -> float:
	var best := INF
	for here in walked:
		if absf(here.y - to.y) < 0.7:
			best = minf(best, Vector2(here.x, here.z).distance_to(Vector2(to.x, to.z)))
	return best

# Points on everything drawn between shin and head height where you can stand
func _in_your_way(kit: RooftopKit) -> Array[String]:
	const SHIN := 0.15
	const HEAD := 1.5
	const STEPS := 6
	var found: Array[String] = []
	for part: WardMesher.Part in kit.parts.values():
		for i in range(0, part.indices.size(), 3):
			var a := part.points[part.indices[i]]
			var b := part.points[part.indices[i + 1]]
			var c := part.points[part.indices[i + 2]]
			for y: float in [RooftopPlan.DECK_Y, RooftopPlan.GARDEN_Y]:
				if maxf(a.y, maxf(b.y, c.y)) < y + SHIN or minf(a.y, minf(b.y, c.y)) > y + HEAD:
					continue
				decks.near_y = y
				for u in STEPS + 1:
					for v in STEPS + 1 - u:
						var p := a + (b - a) * u / STEPS + (c - a) * v / STEPS
						var at := Vector2(p.x, p.z)
						if RooftopPlan.DECK.has_point(at) and decks.can_stand(at) and p.y > decks.floor_at(at) + SHIN and p.y < decks.floor_at(at) + HEAD:
							found.append("%s %s" % [part.name, p.snappedf(0.01)])
	return found

func test_nothing_drawn_stands_where_you_can() -> void:
	var kit := RooftopKit.new()
	kit.build()
	assert_array(_in_your_way(kit)).is_empty()

func test_the_kiosk_stays_inside_its_floor() -> void:
	var kiosk: Kiosk = auto_free(Kiosk.new())
	var floor_taken := RooftopPlan.kiosk_rect().grow(0.05)
	for piece: Node in kiosk.get_children():
		for p in (piece as WardPiece).mesh.get_faces():
			var at := kiosk.transform * (piece as Node3D).transform * p
			if at.y < RooftopPlan.DECK_Y + 1.5:
				assert_bool(floor_taken.has_point(Vector2(at.x, at.z))).is_true()

func test_you_can_walk_up_to_everyone() -> void:
	for id: String in RooftopPlan.PEOPLE:
		assert_float(_closest(RooftopPlan.PEOPLE[id][0])).override_failure_message(id).is_less(REACH)

func test_you_can_walk_up_to_the_kiosk() -> void:
	assert_float(_closest(RooftopPlan.KIOSK_FRONT)).is_less(0.3)

func test_the_garden_is_up_the_stairs() -> void:
	assert_bool(walked.any(func(p: Vector3) -> bool: return is_equal_approx(p.y, RooftopPlan.GARDEN_Y))).is_true()

func test_nobody_walks_off_the_roof() -> void:
	for p in walked:
		assert_bool(RooftopPlan.DECK.has_point(Vector2(p.x, p.z))).is_true()

func test_the_walk_never_drops_or_climbs_more_than_a_step() -> void:
	var walker: Walker = auto_free(Walker.new())
	walker.place(decks, Vector3(RooftopPlan.STAIR_FOOT.x + 0.8, RooftopPlan.DECK_Y, RooftopPlan.STAIR_FOOT.y), 0.0)
	var was := walker.position.y
	for i in 240:
		walker.walk(Vector2(-1, 0), 1.0 / 60.0)
		assert_float(absf(walker.position.y - was)).is_less(0.1)
		was = walker.position.y
	assert_float(was).is_equal_approx(RooftopPlan.GARDEN_Y, 0.01)

func test_the_stairs_side_is_a_rail() -> void:
	decks.near_y = RooftopPlan.DECK_Y
	var beside := Vector2(1.6, RooftopPlan.stair_rect().end.y + 0.35)
	assert_bool(decks.can_stand(beside)).is_true()
	assert_bool(decks.can_stand(beside - Vector2(0, 0.4))).is_false()

func test_nobody_stands_in_anything() -> void:
	for id: String in ["courier", "bo", "yuki", "watcher"]:
		var at: Vector3 = RooftopPlan.PEOPLE[id][0]
		for box in RooftopPlan.solids():
			assert_bool(box.has_point(at + Vector3(0, 1.0, 0))).override_failure_message(id).is_false()

func test_nothing_that_moves_ever_comes_in_over_the_deck_at_head_height() -> void:
	var life: HomeLife = auto_free(HomeLife.new())
	for i in 200:
		life.move(i * 0.7)
		for thing: Node3D in life.get_children():
			if RooftopPlan.DECK.has_point(Vector2(thing.position.x, thing.position.z)):
				assert_float(thing.position.y).is_greater(RooftopPlan.DECK_Y + 1.2)

func test_nothing_painted_on_the_floor_shares_a_height_with_what_it_overlaps() -> void:
	var kit := RooftopKit.new()
	kit.begin_part("floor")
	kit._floor()
	var floor_part: WardMesher.Part = kit.parts.floor
	var laid := {}  # Height -> [shape id, triangle] for each
	for i in range(0, floor_part.indices.size(), 3):
		var corners := Array(floor_part.indices.slice(i, i + 3)).map(func(k: int) -> Vector3: return floor_part.points[k])
		if absf(corners[0].y - corners[1].y) + absf(corners[0].y - corners[2].y) > 0.0001:
			continue
		var flat := PackedVector2Array(corners.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)))
		laid.get_or_add(roundi(corners[0].y * 5000.0), []).append([floor_part.extra[floor_part.indices[i] * 4 + 1], flat])
	var fights := {}
	for at_height: Array in laid.values():
		for i in at_height.size():
			for j in i:
				if at_height[i][0] != at_height[j][0] and _shared_area(at_height[i][1], at_height[j][1]) > 0.0001:
					fights["%d over %d" % [at_height[i][0], at_height[j][0]]] = true
	assert_array(fights.keys()).is_empty()

func _shared_area(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var area := 0.0
	for shared in Geometry2D.intersect_polygons(a, b):
		for i in shared.size():
			area += shared[i].cross(shared[(i + 1) % shared.size()]) / 2.0
	return absf(area)
