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

func test_every_mooring_and_door_is_somewhere_to_stand() -> void:
	var builder := WardBuilder.new(auto_free(Node3D.new()))
	builder.build()
	for dock: String in WardBuilder.DOCKS:
		var step: Vector3 = WardBuilder.DOCKS[dock].step
		assert_bool(builder.walk_map.can_stand(Vector2(step.x, step.z))).override_failure_message(dock).is_true()
		assert_bool(WardBuilder.in_water(WardBuilder.DOCKS[dock].barge)).override_failure_message(dock).is_true()
	var door := WardBuilder.RUI_DOOR + Vector3(0, 0, 1.2)
	assert_bool(builder.walk_map.can_stand(Vector2(door.x, door.z))).is_true()
	var inside := RuiShop.at(RuiShop.DOOR)
	assert_bool(builder.shop.map.can_stand(Vector2(inside.x, inside.z))).is_true()
