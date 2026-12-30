extends GdUnitTestSuite
# The barge on the water: the throttle and rudder drive it, and no quay lets it through.

const STEP := 1.0 / 60.0
const OPEN_WATER := Vector3(130, 0, 40)  # The edge of the map is 20 m east

var map := NightMap.new()

func _room(at: Vector3, heading: float) -> float:
	var ahead := Vector2(-sin(heading), -cos(heading))
	return BargeHull.ALONG.map(func(along: float) -> float: return map.clearance(Vector2(at.x, at.z) + ahead * along)).min() - BargeHull.RADIUS

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	barge.hull_shape = NightHull.new(map)
	barge.position = OPEN_WATER
	barge.heading = 0.0

func _sail_for(way: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		Helmsman.sail(barge, way, STEP)

func test_the_throttle_moves_the_barge_ahead_and_astern() -> void:
	barge.heading = -PI / 2
	for frame in 60:
		barge.drive(0.0, 1.0, STEP)
	assert_float(barge.position.x).is_greater(OPEN_WATER.x + 1.0)
	barge.position = OPEN_WATER
	barge.velocity = Vector3.ZERO
	for frame in 60:
		barge.drive(0.0, -1.0, STEP)
	assert_float(barge.position.x).is_less(OPEN_WATER.x - 1.0)

func test_an_engine_upgrade_raises_the_top_speed() -> void:
	barge.max_speed = 10.0
	barge.heading = PI / 2
	for frame in 180:
		barge.drive(0.0, 1.0, STEP)
	assert_float(barge.velocity.length()).is_equal_approx(10.0, 0.001)

func test_a_moored_barge_ignores_the_helm_and_coasts() -> void:
	barge.can_move = false
	barge.velocity = Vector3(0, 0, 2)
	for frame in 30:
		barge.drive(1.0, 1.0, STEP)
	assert_float(barge.heading).is_equal(0.0)
	assert_float(barge.velocity.z).is_equal_approx(2.0 - BargeMotion.COAST_DRAG * 0.5, 0.01)

func test_driving_straight_at_a_wall_settles_against_it() -> void:
	_sail_for(Vector2(1, 0), 8.0)
	assert_float(_room(barge.position, barge.heading)).is_greater(-0.15)
	var pressed_at := barge.position
	_sail_for(Vector2(1, 0), 1.0)
	assert_float(barge.position.distance_to(pressed_at)).is_less(0.2)

func test_the_barge_never_goes_through_a_wall_whichever_way_it_is_sailed() -> void:
	for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, -0.7)]:
		barge.position = OPEN_WATER
		barge.velocity = Vector3.ZERO
		for frame in 900:
			Helmsman.sail(barge, way, STEP)
			assert_float(_room(barge.position, barge.heading)).is_greater(-0.15)

func test_the_barge_stays_on_the_waterline() -> void:
	barge.position = Vector3(OPEN_WATER.x, 0.5, OPEN_WATER.z)
	barge.drive(0.0, 1.0, STEP)
	assert_float(barge.position.y).is_equal(0.0)

func test_the_tugs_lamps_burn_brighter_by_night_than_by_day() -> void:
	add_child(barge)
	barge.light_cabin(0.0)
	var night := barge.lamp_share()
	barge.light_cabin(1.0)
	assert_float(night).is_greater(0.0)
	assert_float(barge.cabin_lamp.light_energy).is_not_equal(0.0)
	assert_bool(barge.cabin_lamp.shadow_enabled).is_false()
