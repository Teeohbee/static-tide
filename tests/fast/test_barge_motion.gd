extends GdUnitTestSuite
# Boat handling: the triggers push along the heading, ahead or astern, the stick is the rudder, the keel kills
# sideways drift and letting go of everything coasts.

const STEP := 1.0 / 60.0
const TOP := 7.0
const ACCEL := 5.0

var velocity := Vector3.ZERO
var heading := 0.0

func before_test() -> void:
	velocity = Vector3.ZERO
	heading = 0.0

func _helm(rudder: float, throttle: float, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		var next := BargeMotion.boat(velocity, heading, rudder, throttle, TOP, ACCEL, STEP)
		velocity = next.velocity
		heading = next.heading

func _forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func test_the_throttle_pushes_along_the_heading() -> void:
	heading = 0.7
	_helm(0.0, 1.0, 1.0)
	assert_float(velocity.normalized().dot(_forward())).is_equal_approx(1.0, 0.0001)
	assert_float(heading).is_equal_approx(0.7, 0.0001)

func test_full_throttle_reaches_top_speed() -> void:
	_helm(0.0, 1.0, 3.0)
	assert_float(velocity.length()).is_equal_approx(TOP, 0.001)

func test_half_throttle_settles_at_half_speed() -> void:
	_helm(0.0, 0.5, 3.0)
	assert_float(velocity.length()).is_equal_approx(TOP * 0.5, 0.001)

func test_full_astern_backs_up_at_forty_percent() -> void:
	_helm(0.0, -1.0, 3.0)
	assert_float(velocity.dot(_forward())).is_equal_approx(-TOP * BargeMotion.REVERSE_SHARE, 0.001)
	assert_float(heading).is_equal(0.0)

func test_astern_stops_the_boat_sooner_than_coasting() -> void:
	velocity = _forward() * TOP
	_helm(0.0, 0.0, 1.0)
	var coasting := velocity.length()
	velocity = _forward() * TOP
	_helm(0.0, -1.0, 1.0)
	assert_float(velocity.length()).is_less(coasting * 0.5)

func test_the_rudder_alone_never_drives_the_boat() -> void:
	_helm(1.0, 0.0, 2.0)
	assert_float(velocity.length()).is_equal_approx(0.0, 0.0001)

func test_the_bow_goes_the_way_the_stick_does_ahead_and_astern() -> void:
	for throttle: float in [1.0, 0.0, -1.0]:
		before_test()
		_helm(-1.0, throttle, 0.5)
		assert_float(heading).override_failure_message("left at throttle %.0f" % throttle).is_greater(0.0)

func test_the_rudder_bites_harder_at_speed_and_still_turns_a_standing_boat() -> void:
	var at_rest := BargeMotion.boat(Vector3.ZERO, 0.0, 1.0, 0.0, TOP, ACCEL, STEP)
	var at_speed := BargeMotion.boat(Vector3(0, 0, -TOP), 0.0, 1.0, 0.0, TOP, ACCEL, STEP)
	assert_float(absf(at_rest.heading)).is_greater(0.0)
	assert_float(absf(at_speed.heading)).is_greater(absf(at_rest.heading) * 1.5)

func test_a_light_touch_turns_less_than_a_hard_one() -> void:
	var light := BargeMotion.boat(Vector3.ZERO, 0.0, 0.2, 0.0, TOP, ACCEL, STEP)
	var hard := BargeMotion.boat(Vector3.ZERO, 0.0, 1.0, 0.0, TOP, ACCEL, STEP)
	assert_float(absf(light.heading)).is_between(0.0001, absf(hard.heading) * 0.5)

func test_the_keel_halves_sideways_speed_within_half_a_second() -> void:
	velocity = Vector3(4.0, 0, 0)  # Sliding sideways off a heading of north
	_helm(0.0, 0.0, 0.5)
	assert_float(absf(velocity.x)).is_less_equal(2.0)

func test_letting_go_holds_the_heading_and_carries_way() -> void:
	velocity = _forward() * TOP
	_helm(0.0, 0.0, 1.0)
	assert_float(heading).is_equal(0.0)
	assert_float(velocity.length()).is_between(TOP * 0.6, TOP - 0.1)
