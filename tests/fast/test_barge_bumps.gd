extends GdUnitTestSuite
# Running into a wall: the barge bounces off with some of its speed into the wall, keeps most of its speed along
# it, and a hit hard enough to hear knocks once, scaled by the impact.

const STEP := 1.0 / 60.0
const AT_THE_WALL := -PI / 2.0
const OPEN_WATER := Vector3(130, 0, 40)  # The edge of the map is 20 m east

var map := NightMap.new()

func _room(at: Vector3, heading: float) -> float:
	var ahead := Vector2(-sin(heading), -cos(heading))
	return BargeHull.ALONG.map(func(along: float) -> float: return map.clearance(Vector2(at.x, at.z) + ahead * along)).min() - BargeHull.RADIUS

var barge: Barge
var impacts: Array[float] = []
var _near_wall := Vector3.ZERO  # 30 cm short of it

func before_test() -> void:
	barge = auto_free(Barge.new())
	barge.hull_shape = NightHull.new(map)
	add_child(barge)
	barge.position = OPEN_WATER
	barge.bob_scale = 0.0
	impacts.clear()
	var wall := OPEN_WATER
	while _room(wall + Vector3(0.05, 0, 0), AT_THE_WALL) > 0.0:
		wall.x += 0.05
	_near_wall = wall - Vector3(0.3, 0, 0)
	barge.heading = AT_THE_WALL
	barge.bumped.connect(func(impact: float, _at: Vector3) -> void: impacts.append(impact))

func test_a_head_on_hit_bounces_back_with_thirty_to_fifty_percent() -> void:
	var back := BargeMotion.bounce(Vector3(0, 0, -5.0), Vector3(0, 0, 1))
	assert_float(back.z).is_between(5.0 * 0.3, 5.0 * 0.5)
	assert_float(back.x).is_equal(0.0)

func test_a_glancing_hit_keeps_most_of_its_speed_along_the_wall() -> void:
	var along := BargeMotion.bounce(Vector3(5.0, 0, -1.0), Vector3(0, 0, 1))
	assert_float(along.x).is_greater(5.0 * 0.9)
	assert_float(along.z).is_greater_equal(0.0)

func test_a_soft_touch_slides_and_a_hard_knock_bounces() -> void:
	assert_float(BargeMotion.bounce(Vector3(3.0, 0, -0.8), Vector3(0, 0, 1)).z).is_equal_approx(0.0, 0.001)
	assert_float(BargeMotion.bounce(Vector3(3.0, 0, -4.0), Vector3(0, 0, 1)).z).is_greater(1.0)

func test_the_barge_bounces_off_the_quay_it_hits() -> void:
	barge.position = _near_wall - Vector3(2.0, 0, 0)
	barge.velocity = Vector3(6.0, 0, 0)
	for frame in 90:
		barge.drive(0.0, 0.0, STEP)
	assert_float(barge.velocity.x).is_less(0.0)
	assert_float(_room(barge.position, barge.heading)).is_greater_equal(0.0)

func test_a_hard_hit_knocks_once_scaled_by_its_speed() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(6.0, 0, 0)
	for frame in 90:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(1)
	assert_float(impacts[0]).is_equal_approx(6.0 / Barge.MAX_SPEED, 0.05)

func test_a_softer_hit_knocks_softer() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(3.0, 0, 0)
	for frame in 150:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(1)
	assert_float(impacts[0]).is_less(0.5)

func test_holding_the_stick_into_the_quay_does_not_keep_knocking() -> void:
	for frame in 600:
		Helmsman.sail(barge, Vector2(1, 0), STEP)
	var knocks_by_then := impacts.size()
	for frame in 300:
		Helmsman.sail(barge, Vector2(1, 0), STEP)
	assert_int(knocks_by_then).is_between(1, 3)
	assert_int(impacts.size()).is_equal(knocks_by_then)

func test_a_creep_into_the_quay_makes_no_sound() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(0.4, 0, 0)
	for frame in 1200:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(0)
