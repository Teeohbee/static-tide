extends GdUnitTestSuite
# Boat handling: the stick still points where you want to go (relative to the camera), but the hull gets there
# like a boat. Thrust runs along the heading, the keel kills sideways drift, the rudder bites harder at speed and
# pointing behind you backs up instead of spinning round.

const STEP := 1.0 / 60.0
const TOP := 7.0
const ACCEL := 5.0

var velocity := Vector3.ZERO
var heading := 0.0

func before_test() -> void:
	velocity = Vector3.ZERO
	heading = 0.0

func _boat_for(stick: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		var next := BargeMotion.boat(velocity, heading, stick, TOP, ACCEL, STEP)
		velocity = next.velocity
		heading = next.heading

func _forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func test_thrust_only_pushes_along_the_heading() -> void:
	_boat_for(Vector2(0, -1), 1.0)
	assert_float(velocity.x).is_equal_approx(0.0, 0.0001)
	assert_float(velocity.z).is_less(-1.0)

func test_full_stick_ahead_reaches_top_speed() -> void:
	_boat_for(Vector2(0, -1), 3.0)
	assert_float(velocity.length()).is_equal_approx(TOP, 0.001)

func test_the_keel_halves_sideways_speed_within_half_a_second() -> void:
	velocity = Vector3(4.0, 0, 0)  # Sliding sideways off a heading of north
	_boat_for(Vector2.ZERO, 0.5)
	assert_float(absf(velocity.x)).is_less_equal(2.0)

func test_letting_go_coasts_further_than_the_keel_lets_it_slide() -> void:
	velocity = _forward() * TOP
	_boat_for(Vector2.ZERO, 1.0)
	assert_float(velocity.length()).is_greater(TOP * 0.6)

func test_the_rudder_turns_faster_at_speed_than_at_rest() -> void:
	var at_rest := BargeMotion.boat(Vector3.ZERO, 0.0, Vector2(1, 0), TOP, ACCEL, STEP)
	var at_speed := BargeMotion.boat(Vector3(0, 0, -TOP), 0.0, Vector2(1, 0), TOP, ACCEL, STEP)
	assert_float(absf(at_speed.heading)).is_greater(absf(at_rest.heading))

func test_a_standing_barge_still_turns_slowly() -> void:
	var at_rest := BargeMotion.boat(Vector3.ZERO, 0.0, Vector2(1, 0), TOP, ACCEL, STEP)
	assert_float(absf(at_rest.heading)).is_greater(0.0)

func test_the_heading_comes_round_to_where_the_stick_points() -> void:
	_boat_for(Vector2(1, 0), 4.0)
	assert_float(angle_difference(heading, -PI / 2)).is_equal_approx(0.0, 0.02)
	assert_float(velocity.normalized().dot(Vector3(1, 0, 0))).is_greater(0.95)

func test_pointing_behind_backs_up_at_no_more_than_forty_percent() -> void:
	for frame in 300:
		var next := BargeMotion.boat(velocity, heading, Vector2(0, 1), TOP, ACCEL, STEP)
		velocity = next.velocity
		heading = next.heading
		assert_float(velocity.length()).is_less_equal(TOP * BargeMotion.REVERSE_SHARE + 0.001)
	assert_float(velocity.dot(_forward())).is_less(-TOP * BargeMotion.REVERSE_SHARE * 0.9)

func test_backing_up_does_not_spin_the_barge_round() -> void:
	_boat_for(Vector2(0, 1), 3.0)
	assert_float(absf(heading)).is_less(0.01)

func test_the_lightest_push_past_the_deadzone_still_steers() -> void:
	# A tilt of 0.16, as Input.get_vector hands it on past a 0.15 deadzone
	var gentle := WardInput.shaped(Vector2((0.16 - WardInput.STICK_DEADZONE) / (1.0 - WardInput.STICK_DEADZONE), 0))
	var next := BargeMotion.boat(Vector3.ZERO, 0.0, gentle, TOP, ACCEL, STEP)
	assert_float(next.heading).is_not_equal(0.0)

func test_letting_go_holds_the_heading_and_coasts() -> void:
	velocity = _forward() * TOP
	var next := BargeMotion.boat(velocity, heading, Vector2.ZERO, TOP, ACCEL, STEP)
	assert_float(next.heading).is_equal(0.0)
	assert_float(next.velocity.length()).is_less(TOP)

func test_simple_steering_is_the_old_drift_toward_the_stick() -> void:
	var next := BargeMotion.simple(Vector3(TOP, 0, 0), -PI / 2, Vector2(0, -1), TOP, ACCEL, STEP)
	assert_vector(next.velocity).is_equal_approx(Vector3(TOP, 0, 0).move_toward(Vector3(0, 0, -TOP), ACCEL * STEP), Vector3.ONE * 0.0001)
