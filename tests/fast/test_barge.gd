extends GdUnitTestSuite
# Simple steering: the barge drifts toward wherever the stick points and turns to face that way, as it handled
# before boat handling (BargeMotion.boat). Pinned exactly, plus the quay walls, which both models share.

const STEP := 1.0 / 60.0
const OPEN_WATER := Vector3(0, 0, 0)  # Mid main canal

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	barge.position = OPEN_WATER
	barge.heading = 0.0
	barge.simple_steering = true

func _drive_for(stick: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		barge.drive(stick, STEP)

func test_the_open_water_used_here_is_water() -> void:
	assert_bool(WardBuilder.in_water(OPEN_WATER)).is_true()

func test_full_stick_reaches_top_speed_in_one_point_four_seconds() -> void:
	_drive_for(Vector2(1, 0), 1.3)
	assert_float(barge.velocity.length()).is_less(Barge.MAX_SPEED)
	_drive_for(Vector2(1, 0), 0.15)
	assert_float(barge.velocity.length()).is_equal_approx(Barge.MAX_SPEED, 0.001)

func test_half_stick_settles_at_half_speed() -> void:
	_drive_for(Vector2(0.5, 0), 2.0)
	assert_float(barge.velocity.length()).is_equal_approx(Barge.MAX_SPEED * 0.5, 0.001)

func test_letting_go_coasts_to_a_stop_in_about_three_seconds() -> void:
	barge.velocity = Vector3(Barge.MAX_SPEED, 0, 0)
	_drive_for(Vector2.ZERO, 3.0)
	assert_float(barge.velocity.length()).is_greater(0.0)
	_drive_for(Vector2.ZERO, 0.25)
	assert_float(barge.velocity.length()).is_equal(0.0)

func test_a_flick_too_small_to_count_is_the_same_as_letting_go() -> void:
	barge.velocity = Vector3(Barge.MAX_SPEED, 0, 0)
	barge.drive(Vector2(0.01, 0), STEP)
	assert_float(barge.velocity.x).is_equal_approx(Barge.MAX_SPEED - Barge.DRAG * STEP, 0.0001)

func test_velocity_swings_straight_toward_the_stick_with_no_keel() -> void:
	# Already at speed northward, push east (along the canal): the barge slides sideways rather than carving a turn
	barge.velocity = Vector3(0, 0, -Barge.MAX_SPEED)
	_drive_for(Vector2(1, 0), 0.5)
	assert_float(barge.velocity.length()).is_less(Barge.MAX_SPEED)
	assert_float(barge.velocity.normalized().x).is_greater(0.3)
	_drive_for(Vector2(1, 0), 2.0)
	assert_vector(barge.velocity).is_equal_approx(Vector3(Barge.MAX_SPEED, 0, 0), Vector3.ONE * 0.001)

func test_the_heading_turns_to_face_the_stick_at_the_same_rate_at_rest_or_at_speed() -> void:
	barge.drive(Vector2(1, 0), STEP)
	var turned_at_rest := absf(angle_difference(0.0, barge.heading))
	barge.heading = 0.0
	barge.velocity = Vector3(0, 0, -Barge.MAX_SPEED)
	barge.drive(Vector2(1, 0), STEP)
	assert_float(absf(angle_difference(0.0, barge.heading))).is_equal_approx(turned_at_rest, 0.0001)
	_drive_for(Vector2(1, 0), 3.0)
	assert_float(angle_difference(barge.heading, -PI / 2)).is_equal_approx(0.0, 0.01)

func test_pulling_back_turns_the_barge_round_rather_than_reversing() -> void:
	_drive_for(Vector2(1, 0), 2.0)
	_drive_for(Vector2(-1, 0), 3.0)
	assert_float(barge.velocity.x).is_equal_approx(-Barge.MAX_SPEED, 0.001)
	assert_float(absf(angle_difference(barge.heading, PI / 2))).is_less(0.05)

func test_an_engine_upgrade_raises_the_top_speed() -> void:
	barge.max_speed = 10.0
	_drive_for(Vector2(1, 0), 3.0)
	assert_float(barge.velocity.length()).is_equal_approx(10.0, 0.001)

func test_a_moored_barge_ignores_the_stick_and_coasts() -> void:
	barge.can_move = false
	barge.velocity = Vector3(2, 0, 0)
	_drive_for(Vector2(0, -1), 0.5)
	assert_float(barge.velocity.z).is_equal(0.0)
	assert_float(barge.velocity.x).is_equal_approx(2.0 - Barge.DRAG * 0.5, 0.01)

func test_driving_straight_at_the_quay_settles_against_the_wall_and_stays_on_the_water() -> void:
	_drive_for(Vector2(0, -1), 6.0)
	assert_bool(WardBuilder.in_water(barge.position)).is_true()
	var pressed_at := barge.position
	_drive_for(Vector2(0, -1), 1.0)
	assert_float(barge.position.distance_to(pressed_at)).is_less(0.2)

func test_a_slanting_push_into_the_quay_slides_along_it_and_never_into_the_wall() -> void:
	_drive_for(Vector2(0, -1), 6.0)
	_drive_for(Vector2(0.7, -0.7), 0.5)
	assert_float(barge.velocity.z).is_greater_equal(0.0)
	assert_float(barge.velocity.x).is_greater(0.0)
	assert_bool(WardBuilder.in_water(barge.position)).is_true()

func test_the_barge_never_leaves_the_water_whichever_way_it_is_pushed() -> void:
	for stick: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, -0.7)]:
		barge.position = OPEN_WATER
		barge.velocity = Vector3.ZERO
		for frame in 900:
			barge.drive(stick, STEP)
			assert_bool(WardBuilder.in_water(barge.position)).is_true()

func test_the_barge_stays_on_the_waterline() -> void:
	barge.position = Vector3(OPEN_WATER.x, 0.5, OPEN_WATER.z)
	barge.drive(Vector2(1, 0), STEP)
	assert_float(barge.position.y).is_equal(0.0)

func test_boat_handling_is_the_default() -> void:
	assert_bool(auto_free(Barge.new()).simple_steering).is_false()

func test_boat_handling_also_stops_at_the_quay_and_stays_on_the_water() -> void:
	barge.simple_steering = false
	_drive_for(Vector2(0, -1), 8.0)
	assert_bool(WardBuilder.in_water(barge.position)).is_true()
	assert_float(barge.position.z).is_greater(-WardBuilder.CANAL_HALF)

func test_boat_handling_thrusts_along_the_heading() -> void:
	barge.simple_steering = false
	barge.heading = -PI / 2
	_drive_for(Vector2(1, 0), 1.0)
	assert_float(barge.velocity.x).is_greater(1.0)
	assert_float(barge.velocity.z).is_equal_approx(0.0, 0.0001)

func test_night_lamp_reaches_both_sides_at_the_waterline() -> void:
	add_child(barge)
	barge.light_cabin(0.0)
	var lamp := barge.cabin_lamp
	for x: float in [-1.1, 1.1]:
		assert_float(lamp.omni_range).is_greater(lamp.position.distance_to(Vector3(x, 0, 0)))
	assert_bool(lamp.shadow_enabled).is_false()
	barge.light_cabin(1.0)
	assert_float(lamp.light_energy).is_equal_approx(0.9, 0.001)
	assert_float(lamp.omni_range).is_equal(3.5)
