extends GameSuite
# The ward's lamps come on as the clock passes six in the evening, and the look follows the clock round the day

var ward: Ward

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	GameState.hour = 17.99
	ward._apply_time_of_day(true)
	await get_tree().process_frame

func test_passing_six_brings_the_lamps_up_in_a_wave_with_a_buzz() -> void:
	GameState.hour = 18.01
	await get_tree().process_frame
	assert_bool(ward.dusk_wave_running()).is_true()
	assert_array(Audio.cue_history).contains(["neon_buzz"])
	await get_tree().process_frame
	assert_float(ward.look.lamps_held).is_between(0.0, 0.3)
	for frame in int((DuskWave.SECONDS + 1.0) * 60):
		await get_tree().process_frame
	assert_bool(ward.dusk_wave_running()).is_false()
	assert_float(ward.look.lamps_held).is_equal(-1.0)

func test_loading_into_the_evening_has_the_lamps_already_lit_and_no_wave() -> void:
	GameState.hour = 19.0
	ward._apply_time_of_day(true)
	assert_bool(ward.dusk_wave_running()).is_false()
	assert_array(Audio.cue_history).not_contains(["neon_buzz"])
	assert_float(WardHour.at(ward.look.hour, ward.look.rain).lamps).is_greater(0.5)

func test_resting_through_the_wave_ends_it() -> void:
	GameState.hour = 18.01
	await get_tree().process_frame
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_bool(ward.dusk_wave_running()).is_false()

func test_the_look_goes_round_the_day_without_a_jump() -> void:
	var last := Ward.look_hour(0.0)
	for tenth in range(1, 241):
		var now := Ward.look_hour(fposmod(tenth / 10.0, 24.0))
		assert_float(fposmod(now - last, 24.0)).override_failure_message("at %.1f" % (tenth / 10.0)).is_between(0.0, 0.5)
		last = now
