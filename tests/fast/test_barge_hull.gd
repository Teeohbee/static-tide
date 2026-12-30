extends GdUnitTestSuite
# The tug against the night's map: it slides along what it touches, lies still when it's held into something, and backs out

const STEP := 1.0 / 60.0

const POCKET := Vector3(-429, 0, 75)  # Among the washline roofs

var barge: Barge
var map := NightMap.new()
var bumps := 0

func before_test() -> void:
	bumps = 0
	barge = auto_free(Barge.new())
	barge.hull_shape = NightHull.new(map)
	add_child(barge)
	barge.bob_scale = 0.0
	barge.bumped.connect(func(_impact: float, _at: Vector3) -> void: bumps += 1)

func _sail(way: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		Helmsman.sail(barge, way, STEP)

func test_it_lies_still_against_a_wall() -> void:
	barge.position = Vector3(140, 0, 40)
	_sail(Vector2(1, 0), 6.0)
	var at := barge.position
	bumps = 0
	_sail(Vector2(1, 0), 10.0)
	assert_float(barge.position.distance_to(at)).is_less(0.3)
	assert_int(bumps).is_equal(0)

func test_held_into_a_pocket_it_lies_still() -> void:
	barge.position = POCKET
	_sail(Vector2(0, -1), 45.0)
	bumps = 0
	_sail(Vector2(0, -1), 10.0)
	assert_int(bumps).is_equal(0)

func test_nose_on_to_a_wall_going_astern_backs_it_straight_out() -> void:
	barge.position = POCKET
	for frame in 300:
		barge.drive(0.0, 1.0, STEP)
	var nosed_in := barge.position
	for frame in 120:
		barge.drive(0.0, -1.0, STEP)
	assert_float(barge.position.distance_to(nosed_in)).is_greater(2.0)

func test_it_turns_right_round_from_a_standstill_in_its_own_length() -> void:
	barge.position = Vector3(100, 0, 40)
	for frame in 180:
		barge.drive(1.0, 0.0, STEP)
	assert_float(absf(angle_difference(barge.heading, 0.0))).is_greater(PI / 2)
	assert_float(barge.position.distance_to(Vector3(100, 0, 40))).is_less(4.2)

func test_driven_at_a_square_post_on_a_slant_it_slides_round() -> void:
	const START_OFF := 6.0
	for post: Vector2 in [NightMap.BUOY, NightMap.LANTERN]:
		var tried := 0
		for turn in 8:
			var way := Vector2.from_angle(TAU * (turn + 0.5) / 8.0)
			for aside: float in [-0.2, 0.05]:
				var start := post - way * (1.0 + START_OFF) + way.orthogonal() * aside
				barge.position = Vector3(start.x, 0, start.y)
				barge.heading = atan2(-way.x, -way.y)
				barge.velocity = Vector3.ZERO
				if map.clearance(start) < BargeHull.RADIUS + 3.0:
					continue
				tried += 1
				assert_bool(_gets_past(post, way)).override_failure_message("pinned on %s going %s" % [post, way]).is_true()
		assert_int(tried).override_failure_message(str(post)).is_greater(4)

func _gets_past(post: Vector2, way: Vector2) -> bool:
	for frame in roundi(12.0 / STEP):
		barge.drive(0.0, 1.0, STEP)
		if (Vector2(barge.position.x, barge.position.z) - post).dot(way) > 0.0:
			return true
	return false
