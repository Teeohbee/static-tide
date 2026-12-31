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
	const START_OFF := 7.5
	for post: Vector2 in [NightMap.BUOY, NightMap.LANTERN, DrownedStreet.on_the_map(DrownedStreet.SIGN.x, DrownedStreet.SIGN.y)]:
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

func test_a_slow_hand_heading_out_for_any_find_hardly_ever_sticks_on_the_tank_by_home() -> void:
	const TANK := Vector2(-65.09, 22.79)
	var tried := 0
	var held: Array[String] = []
	for place in HaulPlaces.new(map).all:
		var way := (place - TANK).normalized()
		if way.dot(TANK.normalized()) < 0.5 or place.distance_to(TANK) < 30.0:
			continue
		for engine in Upgrades.max_level("engine") + 1:
			_fit(engine)
			for aside: float in [-0.8, 0.0, 0.8]:
				tried += 1
				var start := TANK - way * 10.0 + way.orthogonal() * aside
				barge.position = Vector3(start.x, 0, start.y)
				barge.heading = atan2(-way.x, -way.y)
				barge.velocity = barge.forward() * barge.max_speed
				if not _steers_past(TANK, way, place):
					held.append("%s, %.1f aside, engine %d" % [place, aside, engine])
	assert_int(tried).is_greater(200)
	assert_float(held.size() / float(tried)).override_failure_message("held %d times of %d, bound for %s" % [held.size(), tried, held]).is_less(0.05)

func _steers_past(post: Vector2, way: Vector2, aim: Vector2) -> bool:
	const LOOKS_UP := 24  # Frames
	var rudder := 0.0
	for frame in roundi(15.0 / STEP):
		var at := Vector2(barge.position.x, barge.position.z)
		if (at - post).dot(way) > 0.0:
			return true
		if frame % LOOKS_UP == 0:
			rudder = clampf(angle_difference(barge.heading, atan2(at.x - aim.x, at.y - aim.y)) * -1.5, -1.0, 1.0)
		barge.drive(rudder, 1.0, STEP)
	return false

func _fit(engine: int) -> void:
	var levels := {"engine": engine}
	barge.max_speed = Upgrades.stat(levels, "engine", "speed", Barge.MAX_SPEED)
	barge.accel = Upgrades.stat(levels, "engine", "accel", Barge.ACCEL)

func test_run_hard_into_the_temple_or_its_gate_she_can_always_back_off_and_sail_away() -> void:
	for engine in Upgrades.max_level("engine") + 1:
		_fit(engine)
		for solid: Vector2 in [NightLandmarks.TEMPLE, TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE)]:
			for turn in 16:
				var out := Vector2.from_angle(TAU * turn / 16.0)
				var start := solid + out * 15.0
				if map.clearance(start) < BargeHull.RADIUS + 1.0:
					continue
				barge.position = Vector3(start.x, 0, start.y)
				barge.heading = atan2(out.x, out.y)
				barge.velocity = barge.forward() * barge.max_speed
				_drive(1.0, 5.0)
				_drive(-1.0, 3.0)
				assert_float(map.clearance(Vector2(barge.position.x, barge.position.z))).override_failure_message("held on %s from %s, engine %d" % [solid, out, engine]).is_greater(BargeHull.RADIUS)
				var held := barge.position
				_drive(1.0, 1.0, 1.0)
				_drive(1.0, 3.0)
				assert_float(barge.position.distance_to(held)).override_failure_message("stuck by %s from %s, engine %d" % [solid, out, engine]).is_greater(3.0)

func _drive(throttle: float, seconds: float, rudder := 0.0) -> void:
	for frame in roundi(seconds / STEP):
		barge.drive(rudder, throttle, STEP)
