extends GdUnitTestSuite
# The tug against the ward: it slides along what it touches, lies still when it's held into something, and backs out

const STEP := 1.0 / 60.0

var barge: Barge
var bumps := 0

func before_test() -> void:
	bumps = 0
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.bob_scale = 0.0
	barge.bumped.connect(func(_impact: float, _at: Vector3) -> void: bumps += 1)

func _sail(way: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		Helmsman.sail(barge, way, STEP)

func test_it_lies_still_against_a_wall() -> void:
	barge.position = Vector3(48, 0, -10)
	_sail(Vector2(1, 0), 6.0)
	var at := barge.position
	bumps = 0
	_sail(Vector2(1, 0), 10.0)
	assert_float(barge.position.distance_to(at)).is_less(0.3)
	assert_int(bumps).is_equal(0)

func test_held_into_a_pocket_it_lies_still() -> void:
	barge.position = WardPlaces.SPOTS.canal
	_sail(Vector2(0, -1), 45.0)
	bumps = 0
	_sail(Vector2(0, -1), 10.0)
	assert_int(bumps).is_equal(0)

func test_nose_on_to_a_wall_going_astern_backs_it_straight_out() -> void:
	barge.position = WardPlaces.SPOTS.canal
	for frame in 300:
		barge.drive(0.0, 1.0, STEP)
	var nosed_in := barge.position
	for frame in 120:
		barge.drive(0.0, -1.0, STEP)
	assert_float(barge.position.distance_to(nosed_in)).is_greater(2.0)

func test_it_turns_right_round_from_a_standstill_in_its_own_length() -> void:
	barge.position = Vector3(20, 0, 20)
	for frame in 180:
		barge.drive(1.0, 0.0, STEP)
	assert_float(absf(angle_difference(barge.heading, 0.0))).is_greater(PI / 2)
	assert_float(barge.position.distance_to(Vector3(20, 0, 20))).is_less(4.2)

func test_driven_nearly_straight_at_a_post_or_a_moored_boat_it_slides_round() -> void:
	const START_OFF := 6.0
	for spot: String in ["market", "arcade", "floodgate", "estuary"]:
		var post := Vector2(WardPlaces.LANDMARKS[spot].x, WardPlaces.LANDMARKS[spot].z)
		var tried := 0
		for turn in 8:
			var way := Vector2.from_angle(TAU * turn / 8.0)
			for aside: float in [-0.2, 0.05]:
				var start := post - way * (float(WardPlaces.LANDMARK_ROOM[spot]) + START_OFF) + way.orthogonal() * aside
				barge.position = Vector3(start.x, 0, start.y)
				barge.heading = atan2(-way.x, -way.y)
				barge.velocity = Vector3.ZERO
				if WardPlaces.hull_clearance(barge.position, barge.heading) < 0.0:
					continue
				tried += 1
				assert_bool(_gets_past(post, way)).override_failure_message("pinned on %s going %s" % [spot, way]).is_true()
		assert_int(tried).override_failure_message(spot).is_greater(4)

func _gets_past(post: Vector2, way: Vector2) -> bool:
	for frame in roundi(12.0 / STEP):
		barge.drive(0.0, 1.0, STEP)
		if (Vector2(barge.position.x, barge.position.z) - post).dot(way) > 0.0:
			return true
	return false
