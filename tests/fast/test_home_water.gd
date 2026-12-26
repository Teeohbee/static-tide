extends GdUnitTestSuite

const CELL := 0.5
const TUG_ROOM := 1.75
const OVER_A_SHOULDER := 1.6

func _each_layout(check: Callable) -> void:
	for which in HomePlan.LAYOUTS.size():
		var plan := HomePlan.new(which)
		check.call(plan, HomeWater.new(plan))

func test_every_boat_route_keeps_its_width() -> void:
	_each_layout(func(plan: HomePlan, water: HomeWater) -> void:
		var routes := plan.routes()
		for route: String in routes:
			var by: Array = routes[route].by
			var needs := WardPlaces.HULL_WIDTH * (WardPlaces.MAIN_WIDTHS if routes[route].main else WardPlaces.SIDE_WIDTHS) / 2.0
			for i in by.size() - 1:
				for step in 11:
					var p: Vector2 = (by[i] as Vector2).lerp(by[i + 1], step / 10.0)
					assert_float(_best_near(water, p)).override_failure_message("%s, %s is tight at %s" % [plan.layout.name, route, p]).is_greater(needs - 0.05))

# The routes are drawn roughly, so the middle of the channel is looked for a little to each side
func _best_near(water: HomeWater, p: Vector2) -> float:
	var best := -INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			best = maxf(best, water.clearance(p + Vector2(x, z) * 0.5))
	return best

func test_the_tug_can_sail_from_the_deck_to_every_site() -> void:
	_each_layout(func(plan: HomePlan, water: HomeWater) -> void:
		var start := Vector2i((HomePlan.to_ward(HomePlan.MOORED + Vector2(0, 1.5)) / CELL).round())
		var reached := {start: true}
		var edge: Array[Vector2i] = [start]
		while not edge.is_empty():
			var here: Vector2i = edge.pop_back()
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not reached.has(here + step) and water.clearance(Vector2(here + step) * CELL) > TUG_ROOM:
					reached[here + step] = true
					edge.append(here + step)
		for spot: String in WardPlaces.SPOTS:
			var at := Vector2(WardPlaces.SPOTS[spot].x, WardPlaces.SPOTS[spot].z)
			var near := reached.keys().any(func(cell: Vector2i) -> bool: return (Vector2(cell) * CELL).distance_to(at) < Ward.SPOT_RADIUS - 1.0)
			assert_bool(near).override_failure_message("%s: no way to %s" % [plan.layout.name, spot]).is_true())

func test_the_tug_fits_her_mooring() -> void:
	_each_layout(func(_plan: HomePlan, water: HomeWater) -> void:
		for along: float in WardPlaces.HULL:
			assert_float(water.clearance(HomePlan.to_ward(HomePlan.MOORED + Vector2(along, 0)))).is_greater(WardPlaces.HULL_RADIUS))

func test_no_building_blocks_the_open_water_from_rui_s_bar() -> void:
	var eye := HomePlan.to_ward(Vector2(4.1, 2.0))
	_each_layout(func(_plan: HomePlan, water: HomeWater) -> void:
		for turn: float in [-0.35, -0.2, 0.0, 0.2, 0.35]:
			var way := Vector2.DOWN.rotated(WardPlan.TURN_A + turn)
			for away in range(12, 36, 2):
				assert_float(water.wall_clearance(Vector3(eye.x + way.x * away, OVER_A_SHOULDER, eye.y + way.y * away))).is_greater(0.0))

func test_the_terrace_sees_the_boat() -> void:
	_each_layout(func(plan: HomePlan, water: HomeWater) -> void:
		var eye := HomePlan.at(Vector2(4.0, -0.4), plan.terrace_y() + OVER_A_SHOULDER)
		var tug := HomePlan.at(HomePlan.MOORED, 1.6)
		for i in range(1, 20):
			assert_float(water.wall_clearance(eye.lerp(tug, i / 20.0))).is_greater(0.0))

func test_no_two_roofs_are_the_same_height() -> void:
	var tops := HomePlan.new().buildings().map(func(b: Dictionary) -> float: return b.tiers[-1][1])
	tops.sort()
	for i in tops.size() - 1:
		assert_float(float(tops[i + 1]) - float(tops[i])).is_greater(1.4)
