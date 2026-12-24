extends GdUnitTestSuite

const CELL := 0.1
const FROM := Vector2(-0.5, -9.2)
const CELLS := Vector2i(110, 187)
const BODY_WIDE := 0.6
const NARROWEST := 2.0
const MAIN_PATH := 3.0

func _middle(cell: Vector2i) -> Vector2:
	return FROM + (Vector2(cell) + Vector2.ONE * 0.5) * CELL

func _cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - FROM) / CELL).floor())

# Each cell a body's middle could be over, on one level and the stairs that meet it
func _free(plan: HomePlan, up: bool) -> Dictionary:
	var floors: Array[Rect2] = (HomePlan.TERRACE if up else HomePlan.DECK).duplicate()
	for stair in HomePlan.STAIRS:
		floors.append(stair.rect)
	var solid := plan.in_the_way(up)
	for person in plan.people_on(up):
		solid.append(Rect2(person, Vector2.ZERO).grow(HomePlan.BODY))
	var free := {}
	for x in CELLS.x:
		for y in CELLS.y:
			var p := _middle(Vector2i(x, y))
			if floors.any(func(r: Rect2) -> bool: return r.has_point(p)) and not solid.any(func(r: Rect2) -> bool: return r.has_point(p)):
				free[Vector2i(x, y)] = true
	return free

# The corners of every square this wide that fits
func _squares(free: Dictionary, metres: float) -> Dictionary:
	var side := roundi(metres / CELL)
	var fits := {}
	var run := {}  # The largest square with its last corner here
	for x in CELLS.x:
		for y in CELLS.y:
			var cell := Vector2i(x, y)
			if not free.has(cell):
				continue
			run[cell] = 1 + mini(mini(run.get(cell - Vector2i(1, 0), 0), run.get(cell - Vector2i(0, 1), 0)), run.get(cell - Vector2i.ONE, 0))
			if run[cell] >= side:
				fits[cell - Vector2i.ONE * (side - 1)] = true
	return fits

func _covered(squares: Dictionary, metres: float) -> Dictionary:
	var side := roundi(metres / CELL)
	var covered := {}
	for corner: Vector2i in squares:
		for x in side:
			for y in side:
				covered[corner + Vector2i(x, y)] = true
	return covered

func test_nowhere_you_can_walk_is_under_two_metres_wide() -> void:
	for up: bool in [false, true]:
		var free := _free(HomePlan.new(), up)
		var covered := _covered(_squares(free, NARROWEST), NARROWEST)
		var walked := _covered(_squares(free, BODY_WIDE), BODY_WIDE)
		var tight := walked.keys().filter(func(cell: Vector2i) -> bool: return not covered.has(cell)).map(_middle)
		assert_array(tight).override_failure_message("Tight %s: %s" % ["on the terrace" if up else "on the deck", tight.slice(0, 12)]).is_empty()

func test_a_three_metre_path_runs_from_the_gangplank_to_rui_and_hex() -> void:
	var squares := _squares(_free(HomePlan.new(), false), MAIN_PATH)
	var side := roundi(MAIN_PATH / CELL)
	var holds := func(corner: Vector2i, p: Vector2) -> bool: return Rect2i(corner, Vector2i.ONE * side).has_point(_cell_at(p))
	var edge: Array = squares.keys().filter(func(corner: Vector2i) -> bool: return holds.call(corner, HomePlan.GANGPLANK))
	var reached := {}
	while not edge.is_empty():
		var corner: Vector2i = edge.pop_back()
		if reached.has(corner):
			continue
		reached[corner] = true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if squares.has(corner + step):
				edge.append(corner + step)
	for id: String in ["rui", "hex"]:
		assert_bool(reached.keys().any(func(corner: Vector2i) -> bool: return holds.call(corner, HomePlan.PEOPLE[id].from))) \
			.override_failure_message("No wide path to " + id).is_true()

func test_both_stairs_join_the_deck_to_the_terrace() -> void:
	for which in HomePlan.LAYOUTS.size():
		var plan := HomePlan.new(which)
		for stair in HomePlan.STAIRS:
			var down: Vector2 = (stair.foot - stair.top).normalized()
			assert_float(plan.height_on(stair, stair.top)).is_equal_approx(plan.terrace_y(), 0.01)
			assert_float(plan.height_on(stair, stair.foot)).is_equal_approx(HomePlan.DECK_Y, 0.01)
			assert_bool(HomePlan.TERRACE.any(func(r: Rect2) -> bool: return r.has_point(stair.top - down * 0.1))).is_true()
			assert_bool(HomePlan.DECK.any(func(r: Rect2) -> bool: return r.has_point(stair.foot + down * 0.1))).is_true()

func test_the_stairs_are_no_steeper_than_stairs() -> void:
	for which in HomePlan.LAYOUTS.size():
		for stair in HomePlan.STAIRS:
			var rise: float = HomePlan.LAYOUTS[which].terrace
			assert_float(rad_to_deg(atan(rise / (stair.foot - stair.top).length()))).is_less(38.0)

func test_clutter_stands_against_an_edge() -> void:
	for level: Array in [[HomePlan.DECK, HomePlan.LOW_CLUTTER], [HomePlan.TERRACE, HomePlan.HIGH_CLUTTER]]:
		for id: String in level[1]:
			var r: Rect2 = level[1][id]
			var middle := r.get_center()
			var backs: Array[Vector2] = [Vector2(r.position.x - 0.1, middle.y), Vector2(r.end.x + 0.1, middle.y), Vector2(middle.x, r.position.y - 0.1), Vector2(middle.x, r.end.y + 0.1)]
			assert_bool(backs.any(func(p: Vector2) -> bool: return not (level[0] as Array).any(func(f: Rect2) -> bool: return f.has_point(p)))) \
				.override_failure_message(id + " stands in the open").is_true()

func test_a_place_goes_to_the_ward_and_back() -> void:
	assert_vector(HomePlan.from_ward(HomePlan.to_ward(Vector2(3, 4)))).is_equal_approx(Vector2(3, 4), Vector2.ONE * 0.001)
