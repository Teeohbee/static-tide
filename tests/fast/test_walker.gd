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

# Holds the stick one way until the walker is past the origin, and says whether it got there
func _gets_past(way: Vector2, aside: float, circles: Array) -> bool:
	var start := -way * 2.0 + way.orthogonal() * aside
	walker.place(map, Vector3(start.x, 0, start.y), 0.0)
	for frame in roundi(5.0 / STEP):
		var was := Vector2(walker.position.x, walker.position.z)
		walker.walk(way, STEP)
		var now := Vector2(walker.position.x, walker.position.z)
		assert_float(now.distance_to(was)).is_less_equal(walker.top_speed() * STEP * 1.001)
		for circle: Array in circles:
			assert_float(now.distance_to(circle[0])).is_greater_equal(circle[1] + Walker.RADIUS - 0.0001)
		if now.dot(way) > 1.0:
			return true
	return false

func test_a_walk_nearly_straight_at_a_post_goes_round_it() -> void:
	map.add_circle(Vector2.ZERO, 0.3)
	for jogging: bool in [false, true]:
		walker.jogging = jogging
		for turn in 8:
			for aside: float in [-0.3, -0.02, 0.02, 0.3]:
				var way := Vector2.from_angle(TAU * turn / 8.0 + 0.1)
				assert_bool(_gets_past(way, aside, map.circles)).override_failure_message(
					"stuck going %s, %.2f aside, jogging %s" % [way, aside, jogging]).is_true()

func test_a_gap_between_two_posts_lets_a_walker_through_only_if_they_fit() -> void:
	for gap: float in [0.5, 0.8]:
		map.circles = [[Vector2(0, -0.2 - gap / 2.0), 0.2], [Vector2(0, 0.2 + gap / 2.0), 0.2]]
		assert_bool(_gets_past(Vector2.RIGHT, 0.1, map.circles)).override_failure_message(
			"a gap of %.1f" % gap).is_equal(gap > Walker.RADIUS * 2.0)

func test_going_round_a_post_never_leaves_the_quay() -> void:
	map.areas = [Rect2(-10, -0.8, 20, 1.6)]
	map.add_circle(Vector2(0, 0.2), 0.4)
	_gets_past(Vector2.RIGHT, 0.25, map.circles)
	assert_bool(map.can_stand(Vector2(walker.position.x, walker.position.z), Walker.RADIUS)).is_true()

func test_a_walk_nearly_straight_at_someone_on_a_deck_goes_round_them() -> void:
	var decks := WardDecks.new()
	decks.strips = [WardDecks.Strip.new(Vector3(-5, 0, 0), Vector3(5, 0, 0), 5.0)]
	decks.add_person(Vector3.ZERO)
	map = decks
	for turn in 8:
		var way := Vector2.from_angle(TAU * turn / 8.0 + 0.1)
		assert_bool(_gets_past(way, 0.02, decks.circles_near(0.0))).override_failure_message("stuck going %s" % way).is_true()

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
