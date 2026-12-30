extends GameSuite
# Home's lamps come on as the clock passes six in the evening, and the look follows the clock round the day

var home: Home

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	GameState.hour = 17.99
	home._apply_time_of_day(true)
	await get_tree().process_frame

func test_passing_six_brings_the_lamps_up_in_a_wave_with_a_buzz() -> void:
	GameState.hour = 18.01
	await get_tree().process_frame
	assert_bool(home.dusk_wave_running()).is_true()
	assert_array(Audio.cue_history).contains(["neon_buzz"])
	await get_tree().process_frame
	assert_float(home.look.lamps_held).is_between(0.0, 0.3)
	for frame in int((DuskWave.SECONDS + 1.0) * 60):
		await get_tree().process_frame
	assert_bool(home.dusk_wave_running()).is_false()
	assert_float(home.look.lamps_held).is_equal(-1.0)

func test_loading_into_the_evening_has_the_lamps_already_lit_and_no_wave() -> void:
	GameState.hour = 19.0
	home._apply_time_of_day(true)
	assert_bool(home.dusk_wave_running()).is_false()
	assert_array(Audio.cue_history).not_contains(["neon_buzz"])
	assert_float(WardHour.at(home.look.hour, home.look.rain).lamps).is_greater(0.5)

func test_resting_through_the_wave_ends_it() -> void:
	GameState.hour = 18.01
	await get_tree().process_frame
	GameState.hour = 13.0
	home._apply_time_of_day(true)
	assert_bool(home.dusk_wave_running()).is_false()

func test_the_look_goes_round_the_day_without_a_jump() -> void:
	var last := Zone.look_hour(0.0)
	for tenth in range(1, 241):
		var now := Zone.look_hour(fposmod(tenth / 10.0, 24.0))
		assert_float(fposmod(now - last, 24.0)).override_failure_message("at %.1f" % (tenth / 10.0)).is_between(0.0, 0.5)
		last = now
