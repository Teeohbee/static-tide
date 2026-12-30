extends GdUnitTestSuite
# The hull's pose under way: it banks into a turn, lifts its bow under throttle and dips it coasting, and the
# swell rocks it faster the quicker it goes.

const TOP := 7.0
const ACCEL := 5.0
const STEP := 1.0 / 60.0
const OPEN_WATER := Vector3(130, 0, 40)  # The edge of the map is 20 m east

var map := NightMap.new()

func _room(at: Vector3, heading: float) -> float:
	var ahead := Vector2(-sin(heading), -cos(heading))
	return BargeHull.ALONG.map(func(along: float) -> float: return map.clearance(Vector2(at.x, at.z) + ahead * along)).min() - BargeHull.RADIUS

func _pose(speed: float, yaw_rate: float, surge: float) -> Dictionary:
	return BargeMotion.pose(speed, yaw_rate, surge, TOP, ACCEL)

func test_a_barge_at_rest_sits_level() -> void:
	var pose := _pose(0.0, 0.0, 0.0)
	assert_float(pose.bank).is_equal(0.0)
	assert_float(pose.pitch).is_equal(0.0)
	assert_float(pose.squat).is_equal(0.0)

func test_turning_left_at_speed_banks_into_the_turn() -> void:
	assert_float(_pose(TOP, BargeMotion.TURN_AT_SPEED, 0.0).bank).is_greater(0.0)
	assert_float(_pose(TOP, -BargeMotion.TURN_AT_SPEED, 0.0).bank).is_less(0.0)

func test_turning_at_rest_barely_banks() -> void:
	assert_float(absf(_pose(0.2, BargeMotion.TURN_AT_REST, 0.0).bank)).is_less(deg_to_rad(0.2))

func test_throttle_lifts_the_bow_and_squats_the_stern() -> void:
	var pose := _pose(3.0, 0.0, ACCEL)
	assert_float(pose.pitch).is_greater(0.0)
	assert_float(pose.squat).is_greater(0.0)

func test_coasting_dips_the_bow() -> void:
	assert_float(_pose(5.0, 0.0, -BargeMotion.COAST_DRAG).pitch).is_less(0.0)

func test_the_pose_never_passes_its_limits() -> void:
	for input: Array in [[TOP * 3, 50.0, 100.0], [-TOP * 3, -50.0, -100.0], [TOP, -50.0, 100.0]]:
		var pose := _pose(input[0], input[1], input[2])
		assert_float(absf(pose.bank)).is_less_equal(BargeMotion.BANK_MAX + 0.000001)
		assert_float(absf(pose.pitch)).is_less_equal(BargeMotion.PITCH_MAX + 0.000001)
		assert_float(pose.squat).is_between(0.0, BargeMotion.SQUAT_MAX)

func test_the_swell_rocks_faster_at_speed() -> void:
	assert_float(BargeMotion.bob_rate(TOP, TOP)).is_greater(BargeMotion.bob_rate(0.0, TOP))
	assert_float(BargeMotion.bob_rate(0.0, TOP)).is_equal(1.0)

func test_the_hull_banks_as_the_barge_turns() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = OPEN_WATER
	barge.velocity = Vector3(0, 0, -TOP)
	barge.bob_scale = 0.0
	for frame in 30:
		Helmsman.sail(barge, Vector2(-1, -0.2), STEP)
		barge._process(STEP)
	assert_float(barge.hull.rotation.z).is_greater(deg_to_rad(0.5))

func test_stopped_the_hull_settles_level() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = OPEN_WATER
	barge.velocity = Vector3(0, 0, -TOP)
	barge.bob_scale = 0.0
	for frame in 30:
		Helmsman.sail(barge, Vector2(-1, -0.2), STEP)
		barge._process(STEP)
	barge.velocity = Vector3.ZERO
	barge.can_move = false
	for frame in 120:
		barge.drive(0.0, 0.0, STEP)
		barge._process(STEP)
	assert_float(absf(barge.hull.rotation.z)).is_less(deg_to_rad(0.1))

func test_coasting_astern_dips_the_bow_like_coasting_ahead() -> void:
	var pose := _pose(-2.0, 0.0, BargeMotion.COAST_DRAG)
	assert_float(pose.pitch).is_less(0.0)
	assert_float(pose.squat).is_equal(0.0)

func test_backing_up_under_throttle_lifts_the_bow_like_going_ahead() -> void:
	assert_float(_pose(-2.0, 0.0, -ACCEL).pitch).is_equal_approx(_pose(2.0, 0.0, ACCEL).pitch, 0.000001)

func test_scraping_a_quay_under_throttle_never_pins_the_bow_down() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = OPEN_WATER
	barge.bob_scale = 0.0
	barge.hull_shape = NightHull.new(map)
	while _room(barge.position, -PI / 2.0) > 0.5:
		barge.position.x += 0.5
	barge.heading = -PI / 2.0 + deg_to_rad(20.0)
	for frame in 90:
		Helmsman.sail(barge, Vector2(0.94, -0.34), STEP)
		barge._process(STEP)
		assert_float(barge._pose.pitch).is_greater(-deg_to_rad(0.5))

func test_a_frame_with_no_time_leaves_the_hull_whole() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = OPEN_WATER
	Helmsman.sail(barge, Vector2(0, -1), 0.0)
	barge._process(STEP)
	assert_bool(is_nan(barge.hull.rotation.x) or is_nan(barge.hull.rotation.z)).is_false()
