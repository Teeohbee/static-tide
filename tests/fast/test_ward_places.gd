extends GdUnitTestSuite

const GRID := 0.5

func _flood_water(from: Vector3) -> Dictionary:
	var first := Vector2i((Vector2(from.x, from.z) / GRID).round())
	var seen := {first: true}
	var edge: Array[Vector2i] = [first]
	while not edge.is_empty():
		var at: Vector2i = edge.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + way
			if not seen.has(next) and WardPlaces.clearance(Vector2(next) * GRID) > 1.6:
				seen[next] = true
				edge.append(next)
	return seen

func test_the_tug_can_sail_to_every_spot_and_mooring() -> void:
	var sea := _flood_water(WardPlaces.BARGE_START)
	for spot: String in WardPlaces.SPOTS:
		var p: Vector3 = WardPlaces.SPOTS[spot]
		assert_bool(sea.has(Vector2i((Vector2(p.x, p.z) / GRID).round()))).override_failure_message(spot).is_true()
	for dock: String in WardPlaces.DOCKS:
		var p: Vector3 = WardPlaces.DOCKS[dock].barge
		var near := sea.keys().any(func(q: Vector2i) -> bool: return (Vector2(q) * GRID).distance_to(Vector2(p.x, p.z)) < Ashore.DOCK_RADIUS - 0.5)
		assert_bool(near).override_failure_message(dock).is_true()

func test_the_towers_and_the_city_are_out_of_reach() -> void:
	for p: Vector3 in [WardPlan.on_a(7, 0) + Vector3(-5, 0, -2), WardPlan.on_b(7, 0) + Vector3(5, 0, -2), Vector3(-11, 0, -44), Vector3(0, 0, -70)]:
		assert_bool(WardPlaces.in_water(p, 0.0)).override_failure_message(str(p)).is_false()

func _walk_everywhere(map: WardDecks, from: Vector3) -> Array[Vector3]:
	const STEP := 0.2
	var seen := {}
	var found: Array[Vector3] = []
	var edge: Array[Vector3] = [from]
	while not edge.is_empty():
		var at: Vector3 = edge.pop_back()
		map.near_y = at.y
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var p := Vector2(at.x, at.z) + way * STEP
			var key := Vector3i(roundi(p.x / STEP), roundi(p.y / STEP), 0)
			map.near_y = at.y
			if not map.can_stand(p, Walker.RADIUS):
				continue
			var next := Vector3(p.x, map.floor_at(p), p.y)
			key.z = roundi(next.y)
			if not seen.has(key):
				seen[key] = true
				found.append(next)
				edge.append(next)
		var link := map.link_near(at)
		if not link.is_empty() and not seen.has(link.to):
			seen[link.to] = true
			edge.append(link.to)
	return found

func test_every_level_can_be_walked_to_from_the_landing() -> void:
	var map := WardDecks.of_the_ward()
	var walked := _walk_everywhere(map, WardPlaces.DOCKS.jetty.step)
	for place: Array in [["gallery a", map.stand_at(0, 13, 2.1, 2.0)], ["main bridge", Vector3(0.35, 7.9, -3.0)], ["gallery b", map.stand_at(1, 2, 2.1, 5.0)],
			["high bridge", Vector3(0, 13.6, -9.85)], ["ladder foot", map.stand_at(1, 11.6, 2.1, 5.0)]]:
		var near := walked.any(func(p: Vector3) -> bool: return p.distance_to(place[1]) < 0.6)
		assert_bool(near).override_failure_message(place[0]).is_true()

func test_doors_and_ladders_come_out_on_the_floor() -> void:
	var map := WardDecks.of_the_ward()
	for link in map.links:
		for end: Vector3 in [link.at, link.to]:
			map.near_y = end.y
			assert_bool(map.can_stand(Vector2(end.x, end.z), Walker.RADIUS)).override_failure_message("%s %s" % [link.text, end]).is_true()

func test_the_moorings_step_onto_the_floor() -> void:
	var map := WardDecks.of_the_ward()
	for dock: String in WardPlaces.DOCKS:
		var step: Vector3 = WardPlaces.DOCKS[dock].step
		map.near_y = step.y
		assert_bool(map.can_stand(Vector2(step.x, step.z), Walker.RADIUS)).override_failure_message(dock).is_true()

func test_the_lookout_float_leads_up_to_the_rail() -> void:
	var walked := _walk_everywhere(WardDecks.of_the_ward(), WardPlaces.DOCKS.home.step)
	assert_bool(walked.any(func(p: Vector3) -> bool: return p.distance_to(Vector3(0, WardMore.LOOKOUT_Y, 20.3)) < 0.5)).is_true()

func test_bridges_keep_walkers_off_the_gallery_below() -> void:
	var map := WardDecks.of_the_ward()
	map.near_y = 8.0
	assert_float(map.floor_at(Vector2(-7.6, -3.85))).is_greater(7.5)
	map.near_y = 2.0
	assert_float(map.floor_at(Vector2(-7.6, -3.85))).is_equal_approx(2.0, 0.01)
