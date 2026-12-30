extends GameSuite

const STEP := 1.0 / 60.0
const OUT_AT_SEA := Vector2(-300, 90)

var sea: NightSea
var tug: NightTug

func before_test() -> void:
	super()
	sea = NightSea.new()
	sea.gusts.rng.seed = 3
	tug = auto_free(NightTug.new())
	tug.sea = sea
	add_child(tug)
	tug.set_process(false)

func _sail(weather: String, seconds: float, each_frame := Callable(), helm := Callable()) -> void:
	sea.swell = 0.0
	sea.gusts.cast_off(weather)
	tug.position = Vector3(OUT_AT_SEA.x, 0, OUT_AT_SEA.y)
	tug.heading = PI / 2.0
	for frame in int(seconds / STEP):
		sea.time += STEP
		sea.gusts.step(tug.at(), Vector2(tug.velocity.x, tug.velocity.z), true, STEP)
		tug.drive(helm.call() if helm.is_valid() else 0.0, 0.0 if not helm.is_valid() else 1.0, STEP)
		if each_frame.is_valid():
			each_frame.call()

func test_only_a_downpour_and_a_storm_have_gusts() -> void:
	for weather: String in Calendar.WEATHERS:
		var most := [0.0]
		_sail(weather, 60.0, func() -> void: most[0] = maxf(most[0], sea.gusts.strength))
		assert_bool(most[0] > 0.0).override_failure_message(weather).is_equal(weather in ["downpour", "storm"])

func test_the_push_comes_with_the_patch_and_goes_its_way() -> void:
	var before_it := [Vector2.INF]
	var pushed := [Vector2.ZERO]
	_sail("storm", 45.0, func() -> void:
		if sea.gusts.felt(tug.at()) <= 0.0:
			before_it[0] = tug.at()
			return
		pushed[0] += (tug.at() - before_it[0])
		before_it[0] = tug.at()
		var going := Vector2(tug.velocity.x, tug.velocity.z)
		if sea.gusts.felt(tug.at()) > 0.3:
			assert_float(going.dot(sea.gusts.way)).is_greater(0.0))
	assert_float((pushed[0] as Vector2).length()).is_greater(1.0)

func test_it_is_seen_some_seconds_before_it_is_felt() -> void:
	var seen := [0.0, INF]
	_sail("storm", 40.0, func() -> void:
		if sea.gusts.strength > 0.0 and sea.gusts.felt(tug.at()) <= 0.0 and seen[1] == INF:
			seen[0] += STEP
		elif sea.gusts.felt(tug.at()) > 0.0:
			seen[1] = seen[0])
	assert_float(seen[1]).is_between(2.0, 6.0)

func test_it_comes_off_her_bow_on_the_way_out_and_never_against_the_wind() -> void:
	for going: Vector2 in [-NightSea.WIND, NightSea.WIND]:
		for blow in 20:
			sea.gusts.cast_off("storm")
			while sea.gusts.strength <= 0.0:
				sea.gusts.step(OUT_AT_SEA, going * 4.0, true, STEP)
			assert_float(sea.gusts.way.dot(NightSea.WIND)).is_greater(-0.001)
			assert_float(absf(sea.gusts.way.dot(going.orthogonal()))).is_greater(0.7)
			assert_float(sea.gusts.way.dot(going)).is_less(0.001)

func test_a_gust_is_spent_before_the_next_one_blows() -> void:
	var last := {"way": sea.gusts.way, "strength": 0.0, "blown": 0}
	_sail("storm", 1800.0, func() -> void:
		if sea.gusts.way != last.way:
			last.blown += 1
			assert_float(last.strength).is_zero()
		last.way = sea.gusts.way
		last.strength = sea.gusts.strength)
	assert_int(last.blown).is_greater(50)

func test_the_slowest_engine_holds_its_line_across_the_hardest_gusts() -> void:
	var furthest := [0.0]
	_sail("storm", 120.0, func() -> void: furthest[0] = maxf(furthest[0], absf(tug.position.z - OUT_AT_SEA.y)),
		func() -> float: return clampf((OUT_AT_SEA.y - tug.position.z) * -0.12 - angle_difference(tug.heading, PI / 2.0) * 2.5, -1.0, 1.0))
	assert_float(furthest[0]).is_between(0.3, 4.0)

func test_still_water_is_out_of_the_wind() -> void:
	sea.gusts.cast_off("storm")
	sea.gusts.strength = 1.0
	sea.gusts.middle = OUT_AT_SEA
	assert_float(sea.gusts.felt(OUT_AT_SEA)).is_greater(0.5)
	sea.gusts.still.assign([Vector4(OUT_AT_SEA.x, OUT_AT_SEA.y, 5.0, 0.0)])
	assert_float(sea.gusts.felt(OUT_AT_SEA)).is_zero()

func test_a_gust_dies_when_she_stops_to_work_and_no_more_come() -> void:
	sea.gusts.cast_off("storm")
	while sea.gusts.strength <= 0.0:
		sea.gusts.step(OUT_AT_SEA, Vector2.ZERO, true, STEP)
	for frame in int(60.0 / STEP):
		sea.gusts.step(OUT_AT_SEA, Vector2.ZERO, false, STEP)
		if frame * STEP > NightGusts.DIES:
			assert_float(sea.gusts.strength).is_zero()

func test_the_hardest_gust_never_pins_her_against_what_stands_in_the_water() -> void:
	const HOLDS := 6.0  # Seconds, longer than any gust
	var map := NightMap.new()
	tug.hull_shape = NightHull.new(map)
	sea.swell = 1.0
	var gate := TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE)
	var cinema := DrownedStreet.on_the_map(DrownedStreet.SIGN.x, DrownedStreet.SIGN.y)
	var played := 0
	for stands: Vector2 in [NightLandmarks.TEMPLE, gate, cinema, NightLandmarks.MACHINE]:
		for side in 8:
			var out := Vector2.RIGHT.rotated(side * TAU / 8.0)
			var start := stands
			while map.clearance(start) < BargeHull.RADIUS + 1.0 and start.distance_to(stands) < 20.0:
				start += out * 0.5
			if map.clearance(start) < BargeHull.RADIUS + 1.0:
				continue
			for heading: float in [atan2(-out.y, out.x), atan2(out.y, -out.x), atan2(out.x, out.y)]:
				played += 1
				tug.position = Vector3(start.x, 0, start.y)
				tug.velocity = Vector3.ZERO
				tug.heading = heading
				_hold(HOLDS, -out, 0.0)
				var held_at := tug.at()
				assert_float(map.clearance(held_at)).is_greater(0.0)
				_hold(HOLDS, -out, -1.0)
				var astern := tug.at().distance_to(held_at)
				_hold(HOLDS, -out, 1.0)
				assert_float(maxf(astern, tug.at().distance_to(held_at))).override_failure_message("Pinned at %s, heading %.1f" % [held_at, heading]).is_greater(5.0)
	assert_int(played).is_greater(60)

func _hold(seconds: float, way: Vector2, throttle: float) -> void:
	for frame in int(seconds / STEP):
		sea.time += STEP
		sea.gusts.strength = 1.0
		sea.gusts.way = way
		sea.gusts.middle = tug.at()
		tug.drive(0.0, throttle, STEP)
