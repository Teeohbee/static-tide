extends GdUnitTestSuite
# How the fisher walks: quick to full pace, turns to face the stick, slides along whatever is in the way. An
# unhurried 2.2 m/s at full tilt; the Brisk walk setting puts back the old 3.4.

const STEP := 1.0 / 60.0

var walker: Walker
var map: WalkMap

func before_test() -> void:
	map = WalkMap.new(1.2)
	map.add_area(Rect2(-10, -10, 20, 20))
	walker = auto_free(Walker.new())
	walker.place(map, Vector3.ZERO, 0.0)

func _walk_for(stick: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		walker.walk(stick, STEP)

func test_full_stick_reaches_walking_pace_in_about_a_fifth_of_a_second() -> void:
	_walk_for(Vector2(1, 0), 0.2)
	assert_float(walker.speed()).is_less(Walker.SPEED)
	_walk_for(Vector2(1, 0), 0.05)
	assert_float(walker.speed()).is_equal_approx(Walker.SPEED, 0.001)

func test_full_tilt_is_an_unhurried_two_point_two_metres_a_second() -> void:
	_walk_for(Vector2(0, -1), 1.0)
	assert_float(walker.speed()).is_equal_approx(2.2, 0.001)

func test_brisk_walk_puts_back_three_point_four() -> void:
	walker.brisk = true
	_walk_for(Vector2(0, -1), 1.0)
	assert_float(walker.speed()).is_equal_approx(3.4, 0.001)

func test_a_brisk_walker_still_reaches_pace_in_about_a_fifth_of_a_second() -> void:
	walker.brisk = true
	_walk_for(Vector2(1, 0), 0.2)
	assert_float(walker.speed()).is_less(Walker.BRISK_SPEED)
	_walk_for(Vector2(1, 0), 0.05)
	assert_float(walker.speed()).is_equal_approx(Walker.BRISK_SPEED, 0.001)

func test_half_stick_walks_at_half_pace() -> void:
	_walk_for(Vector2(0.5, 0), 1.0)
	assert_float(walker.speed()).is_equal_approx(Walker.SPEED * 0.5, 0.001)

func test_a_stick_pushed_past_its_edge_walks_no_faster() -> void:
	_walk_for(Vector2(1, 1), 1.0)
	assert_float(walker.speed()).is_equal_approx(Walker.SPEED, 0.001)

func test_letting_go_stops_in_about_a_fifth_of_a_second() -> void:
	_walk_for(Vector2(1, 0), 1.0)
	_walk_for(Vector2.ZERO, 0.25)
	assert_float(walker.speed()).is_equal(0.0)

func test_the_walker_turns_to_face_the_way_it_walks() -> void:
	_walk_for(Vector2(1, 0), 0.5)
	assert_float(angle_difference(walker.heading, -PI / 2)).is_equal_approx(0.0, 0.01)

func test_the_walker_stands_on_the_map_floor() -> void:
	walker.walk(Vector2(1, 0), STEP)
	assert_float(walker.position.y).is_equal_approx(1.2, 0.0001)

func test_walking_into_the_quay_edge_stops_there() -> void:
	_walk_for(Vector2(0, -1), 6.0)
	assert_bool(map.can_stand(Vector2(walker.position.x, walker.position.z), Walker.RADIUS)).is_true()
	assert_float(walker.speed()).is_equal(0.0)

func test_a_slanting_walk_along_the_edge_slides_along_it() -> void:
	_walk_for(Vector2(0, -1), 6.0)
	var edge_z := walker.position.z
	_walk_for(Vector2(0.7, -0.7), 0.5)
	assert_float(walker.position.z).is_equal_approx(edge_z, Walker.SPEED * STEP)  # Stops up to a step short of the edge
	assert_float(walker.velocity.x).is_greater(0.0)
	assert_float(walker.velocity.z).is_equal(0.0)

func test_a_lamp_post_stops_the_walker_rather_than_being_walked_through() -> void:
	map.add_circle(Vector2(3, 0), 0.4)
	_walk_for(Vector2(1, 0), 2.0)
	assert_float(walker.position.x).is_less(3.0 - 0.4 - Walker.RADIUS + 0.01)

func test_steps_are_as_long_as_the_legs_reach_at_full_pace() -> void:
	var steps := [0]
	walker.stepped.connect(func() -> void: steps[0] += 1)
	add_child(walker)
	walker.velocity = Vector3(Walker.SPEED, 0, 0)
	walker._stride = 1.0
	for frame in 60:
		walker._process(STEP)
	assert_int(steps[0]).is_between(3, 4)  # 2.2 m in a second, at 0.67 m a step

func test_even_a_light_push_turns_the_walker_to_face_it() -> void:
	_walk_for(WardInput.shaped(Vector2(0.06, 0)), 1.0)
	assert_float(angle_difference(walker.heading, -PI / 2)).is_equal_approx(0.0, 0.05)

func test_a_brisk_walk_takes_quicker_steps_of_the_same_length() -> void:
	var steps := [0]
	walker.stepped.connect(func() -> void: steps[0] += 1)
	add_child(walker)
	walker.brisk = true
	walker.velocity = Vector3(Walker.BRISK_SPEED, 0, 0)
	walker._stride = 1.0
	for frame in 60:
		walker._process(STEP)
	assert_int(steps[0]).is_between(4, 6)  # 3.4 m in a second, at 0.68 m a step

func test_holding_the_jog_goes_faster_than_a_brisk_walk_and_letting_go_walks_again() -> void:
	walker.jogging = true
	for frame in 60:
		walker.walk(Vector2(1, 0), 1.0 / 60.0)
	assert_float(walker.speed()).is_equal_approx(Walker.JOG_SPEED, 0.01)
	assert_float(Walker.JOG_SPEED).is_greater(Walker.BRISK_SPEED)
	walker.jogging = false
	for frame in 30:
		walker.walk(Vector2(1, 0), 1.0 / 60.0)
	assert_float(walker.speed()).is_equal_approx(Walker.SPEED, 0.01)
