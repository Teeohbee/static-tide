extends GameSuite
# The floor the fisher walks on: rectangles that join up, things in the way, and sliding along walls.

func test_overlapping_areas_join_without_a_seam() -> void:
	var map := WalkMap.new()
	map.add_area(Rect2(0, 0, 10, 2))
	map.add_area(Rect2(8, 1.9, 2, 10))
	assert_bool(map.can_stand(Vector2(9, 1.95))).is_true()
	assert_bool(map.can_stand(Vector2(9, 8))).is_true()
	assert_bool(map.can_stand(Vector2(4, 5))).is_false()

func test_a_body_keeps_its_radius_off_the_edge() -> void:
	var map := WalkMap.new()
	map.add_area(Rect2(0, 0, 10, 2))
	assert_bool(map.can_stand(Vector2(5, 0.1), 0.3)).is_false()
	assert_bool(map.can_stand(Vector2(5, 0.4), 0.3)).is_true()

func test_circles_and_blocks_are_in_the_way() -> void:
	var map := WalkMap.new()
	map.add_area(Rect2(0, 0, 10, 10))
	map.add_circle(Vector2(5, 5), 0.5)
	map.add_block(Rect2(1, 1, 2, 2))
	assert_bool(map.can_stand(Vector2(5, 5.6), 0.3)).is_false()
	assert_bool(map.can_stand(Vector2(2, 2), 0.3)).is_false()
	assert_bool(map.can_stand(Vector2(7, 7), 0.3)).is_true()

func test_walking_into_a_wall_slides_along_it() -> void:
	var map := WalkMap.new()
	map.add_area(Rect2(0, 0, 10, 2))
	var p := map.slide(Vector2(5, 1.6), Vector2(0.5, 0.5), 0.3)
	assert_float(p.x).is_equal_approx(5.5, 0.001)
	assert_float(p.y).is_equal_approx(1.6, 0.001)

func test_every_mooring_and_both_sides_of_ruis_door_are_somewhere_to_stand() -> void:
	var ward: Ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	var can_stand := func() -> bool: return ward.walker.map.can_stand(Vector2(ward.walker.position.x, ward.walker.position.z), Walker.RADIUS)
	for dock: String in WardPlaces.DOCKS:
		ward.shore.go(dock)
		assert_bool(can_stand.call()).override_failure_message(dock).is_true()
	ward.shore.enter_shop()
	assert_bool(can_stand.call()).override_failure_message("inside the shop door").is_true()
	ward.shore.leave_shop()
	assert_bool(can_stand.call()).override_failure_message("outside the shop door").is_true()
