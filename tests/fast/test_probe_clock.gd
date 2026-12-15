extends GdUnitTestSuite
# When the canal's reflection probes need taking again as the day turns

func _requests(clock: ProbeClock, daylights: Array) -> int:
	var count := 0
	for daylight: float in daylights:
		if clock.needs_recapture(daylight):
			count += 1
	return count

func _a_day_from(hour: float) -> Array:
	var daylights := []
	for step in 24 * 12:
		var h := fmod(hour + step / 12.0, 24.0)
		daylights.append(clampf(smoothstep(5.0, 8.0, h) - smoothstep(17.5, 20.0, h), 0.0, 1.0))
	return daylights

func test_a_whole_day_asks_twice_once_at_nightfall_and_once_at_full_day() -> void:
	var clock := ProbeClock.new()
	clock.needs_recapture(0.0)
	assert_int(_requests(clock, _a_day_from(0.0))).is_equal(2)

func test_nightfall_asks_once_night_has_arrived() -> void:
	var clock := ProbeClock.new()
	clock.needs_recapture(1.0)
	assert_int(_requests(clock, [0.9, 0.5, 0.2])).is_equal(0)
	assert_bool(clock.needs_recapture(ProbeClock.NIGHT_BELOW - 0.01)).is_true()
	assert_int(_requests(clock, [0.0, 0.0, 0.05])).is_equal(0)

func test_a_dusk_that_wavers_does_not_keep_asking() -> void:
	var clock := ProbeClock.new()
	clock.needs_recapture(1.0)
	assert_int(_requests(clock, [0.5, 0.95, 0.4, 0.92, 0.6])).is_equal(0)

func test_the_first_look_does_not_ask_because_the_probes_have_just_been_taken() -> void:
	assert_bool(ProbeClock.new().needs_recapture(0.0)).is_false()
	assert_bool(ProbeClock.new().needs_recapture(1.0)).is_false()
