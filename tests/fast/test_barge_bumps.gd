extends GdUnitTestSuite
# Running into a quay: the barge bounces off with some of its speed into the wall, keeps most of its speed along
# it, and a hit hard enough to hear knocks, rumbles, shakes the camera and throws spray, all scaled by the impact.

const STEP := 1.0 / 60.0
const OPEN_WATER := Vector3(30, 0, -46)  # The edge of the ward is a few metres up -z

var barge: Barge
var impacts: Array[float] = []
var _near_wall := Vector3.ZERO  # 30 cm short of it

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = OPEN_WATER
	barge.bob_scale = 0.0
	impacts.clear()
	var wall := OPEN_WATER
	while WardPlaces.hull_clearance(wall + Vector3(0, 0, -0.05), 0.0) > 0.0:
		wall.z -= 0.05
	_near_wall = wall + Vector3(0, 0, 0.3)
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
	barge.position = _near_wall + Vector3(0, 0, 2.0)
	barge.velocity = Vector3(0, 0, -6.0)
	for frame in 90:
		barge.drive(0.0, 0.0, STEP)
	assert_float(barge.velocity.z).is_greater(0.0)
	assert_bool(WardPlaces.hull_clearance(barge.position, barge.heading) >= 0.0).is_true()

func test_a_hard_hit_knocks_once_scaled_by_its_speed() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(0, 0, -6.0)
	for frame in 90:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(1)
	assert_float(impacts[0]).is_equal_approx(6.0 / Barge.MAX_SPEED, 0.05)

func test_a_softer_hit_knocks_softer() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(0, 0, -3.0)
	for frame in 150:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(1)
	assert_float(impacts[0]).is_less(0.5)

func test_holding_the_stick_into_the_quay_does_not_keep_knocking() -> void:
	barge.heading = 0.0
	for frame in 600:
		Helmsman.sail(barge, Vector2(0, -1), STEP)
	var knocks_by_then := impacts.size()
	for frame in 300:
		Helmsman.sail(barge, Vector2(0, -1), STEP)
	assert_int(knocks_by_then).is_between(1, 3)
	assert_int(impacts.size()).is_equal(knocks_by_then)

func test_a_creep_into_the_quay_makes_no_sound() -> void:
	barge.position = _near_wall
	barge.velocity = Vector3(0, 0, -0.4)
	for frame in 1200:
		barge.drive(0.0, 0.0, STEP)
	assert_int(impacts.size()).is_equal(0)

func test_the_camera_shakes_and_settles_within_a_third_of_a_second() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	var rig := CameraRig.new(camera, barge, null, WalkMap.new())
	rig.snap(CameraRig.Shot.SAIL)
	rig.update(STEP, CameraRig.Shot.SAIL)
	var still := camera.global_position
	rig.shake(1.0)
	rig.update(STEP, CameraRig.Shot.SAIL)
	assert_float(camera.global_position.distance_to(still)).is_greater(0.02)
	for frame in 20:
		rig.update(STEP, CameraRig.Shot.SAIL)
	assert_float(camera.global_position.distance_to(still)).is_less(0.01)
