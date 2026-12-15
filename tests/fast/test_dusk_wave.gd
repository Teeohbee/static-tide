extends GdUnitTestSuite
# At 18:00 the signs come on in a wave down the canal

func test_signs_are_off_by_day_on_by_night_and_fade_off_after_dawn() -> void:
	assert_float(DuskWave.signs_on(13.0)).is_equal(0.0)
	assert_float(DuskWave.signs_on(23.0)).is_equal(1.0)
	assert_float(DuskWave.signs_on(3.0)).is_equal(1.0)
	assert_float(DuskWave.signs_on(7.0)).is_between(0.01, 0.99)
	assert_float(DuskWave.signs_on(17.9)).is_equal(0.0)
	assert_float(DuskWave.signs_on(18.0)).is_equal(1.0)

func test_a_lit_sign_at_dusk_is_clearly_brighter_than_an_unlit_one() -> void:
	var daylight_at_six := 1.0 - smoothstep(17.5, 20.0, 18.0)
	assert_float(DuskWave.sign_dim(daylight_at_six, 1.0) - DuskWave.sign_dim(daylight_at_six, 0.0)).is_greater(0.3)
	assert_float(DuskWave.sign_dim(0.0, 1.0)).is_equal(1.0)
	assert_float(DuskWave.sign_dim(1.0, 0.0)).is_equal(DuskWave.DAY_DIM)

func test_the_clock_crossing_six_starts_it_and_nothing_else_does() -> void:
	assert_bool(DuskWave.crossed(17.99, 18.01)).is_true()
	assert_bool(DuskWave.crossed(18.01, 18.02)).is_false()
	assert_bool(DuskWave.crossed(17.0, 17.5)).is_false()
	assert_bool(DuskWave.crossed(23.99, 0.01)).is_false()

func test_the_wave_runs_from_the_nearest_sign_to_the_farthest_over_its_length() -> void:
	var delays := DuskWave.delays([Vector3(10, 0, 0), Vector3(40, 0, 0), Vector3(0, 0, 0), Vector3(25, 0, 0)], Vector3.ZERO)
	assert_float(delays[2]).is_equal(0.0)
	assert_float(delays[1]).is_equal_approx(DuskWave.SECONDS, 0.001)
	assert_bool(delays[0] < delays[3] and delays[3] < delays[1]).is_true()

func test_each_sign_stutters_on_and_then_stays_on() -> void:
	assert_float(DuskWave.switched(-0.1)).is_equal(0.0)
	assert_float(DuskWave.switched(DuskWave.SWITCH_SECONDS + 0.01)).is_equal(1.0)
	var during := []
	for step in 10:
		during.append(DuskWave.switched(DuskWave.SWITCH_SECONDS * step / 10.0))
	assert_bool(during.has(1.0) and during.min() < 0.5).is_true()
