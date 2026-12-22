extends GdUnitTestSuite
# The bed (rain, hum, music, engine, water) steps back at the terminal and further before a landing, then returns

const DT := 1.0 / 60.0

var barge: Barge

func before_test() -> void:
	Ambience.at_terminal = false
	Ambience.on_water = true
	Ambience.set_weather("drizzle")
	Ambience.rain_offset_db = 0.0
	Ambience.music_volume_db = Ambience.MUSIC_DB
	Audio.set_indoors(false)
	Ambience.indoors = false
	barge = auto_free(Barge.new())
	add_child(barge)
	_run(8.0)

func after_test() -> void:
	Ambience.at_terminal = false
	Ambience.rain_offset_db = 0.0
	Ambience.music_volume_db = Ambience.MUSIC_DB
	_run(8.0)

func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())

# Not Ambience._process: racing the score's clock ahead of its tweens would leave chords piled up for the next suite
func _run(seconds: float, progress := -1.0, dt := DT) -> void:
	for frame in roundi(seconds / dt):
		if progress >= 0.0:
			Ambience.approach_landing(progress)
		Ambience._process_bed(dt)
		Ambience._process_rain(dt)
		Audio._process(dt)

func _music_bus_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Ambience.MUSIC_BUS))

# The heavy rain gusts, so the light rain stands for the rain
func _bed() -> Dictionary:
	return {"rain": Ambience.rain_players.light.volume_db, "hum": Ambience.hum_player.volume_db, "music": _music_bus_db(),
		"engine": Audio.engine_player.volume_db, "water": Audio.water_player.volume_db}

func _assert_bed_moved(from: Dictionary, by_db: float) -> void:
	var now := _bed()
	for part: String in from:
		assert_float(now[part] - from[part]).override_failure_message("%s moved %.2f dB, not %.2f" % [part, now[part] - from[part], by_db]) \
			.is_equal_approx(by_db, 2.0 * Ambience.VOLUME_STEP_DB)

func test_the_whole_bed_steps_back_at_the_terminal_and_returns_on_deck() -> void:
	var on_deck := _bed()
	Ambience.at_terminal = true
	_run(4.0)
	_assert_bed_moved(on_deck, Ambience.BED_TERMINAL_DB)
	Ambience.at_terminal = false
	_run(6.0)
	_assert_bed_moved(on_deck, 0.0)

func test_it_steps_back_further_before_a_landing_on_deck_or_at_the_terminal() -> void:
	var on_deck := _bed()
	_run(4.0, 0.95)
	_assert_bed_moved(on_deck, Ambience.BED_LANDING_DB)
	Ambience.at_terminal = true
	_run(4.0, 0.95)
	_assert_bed_moved(on_deck, Ambience.BED_LANDING_DB)
	assert_float(Ambience.BED_LANDING_DB).is_less(Ambience.BED_TERMINAL_DB)

func test_a_catch_still_far_off_leaves_the_bed_alone() -> void:
	var on_deck := _bed()
	_run(4.0, 0.4)
	_assert_bed_moved(on_deck, 0.0)

func test_a_fish_running_back_out_lets_the_bed_return() -> void:
	var on_deck := _bed()
	_run(4.0, 0.95)
	_run(6.0, 0.2)
	_assert_bed_moved(on_deck, 0.0)

func test_the_quiet_holds_past_the_landing_then_the_bed_comes_back_gently() -> void:
	var on_deck := _bed()
	_run(4.0, 0.95)
	_run(TraceApp.SURFACING_SECONDS + 0.5)
	_assert_bed_moved(on_deck, Ambience.BED_LANDING_DB)
	var was := _bed()
	for half_second in 20:
		_run(0.5)
		var now := _bed()
		for part: String in now:
			assert_float(now[part] - was[part]).override_failure_message(part).is_less(3.0)
		was = now
	_assert_bed_moved(on_deck, 0.0)

func test_the_players_volumes_still_count_in_full() -> void:
	Ambience.at_terminal = true
	_run(4.0)
	var quiet := _bed()
	Ambience.rain_offset_db = -12.0
	Ambience.music_volume_db = Ambience.MUSIC_DB - 12.0
	_run(2.0)
	var now := _bed()
	for part: String in ["rain", "hum", "music"]:
		assert_float(now[part] - quiet[part]).override_failure_message(part).is_equal_approx(-12.0, 2.0 * Ambience.VOLUME_STEP_DB)
	Ambience.at_terminal = false
	_run(6.0)
	assert_float(_music_bus_db()).is_equal_approx(Ambience.MUSIC_DB - 12.0, 0.001)

func test_the_score_hushes_at_the_terminal_and_comes_back_to_the_quiet_bed() -> void:
	Ambience.at_terminal = true
	_run(4.0)
	Ambience.hush(true, 0.1)
	await get_tree().create_timer(0.3).timeout
	assert_float(_music_bus_db()).is_less_equal(Ambience.SILENT_DB)
	Ambience.hush(false, 0.1)
	await get_tree().create_timer(0.3).timeout
	assert_float(_music_bus_db()).is_equal_approx(Ambience.MUSIC_DB + Ambience.BED_TERMINAL_DB, Ambience.VOLUME_STEP_DB)

func test_silent_rain_layers_stay_silent() -> void:
	Ambience.at_terminal = true
	_run(4.0)
	assert_float(Ambience.rain_players.roof.volume_db).is_equal(RainMix.SILENT_DB)

func test_the_strain_on_the_line_is_not_the_bed() -> void:
	for frame in 180:
		Audio.reel_winch(1.0, 1.0)
		Audio.strain_cable(1.0)
		_run(DT, 0.95)
	assert_float(Audio.winch_player.volume_db).is_equal_approx(Audio.WINCH_FULL_DB, Ambience.VOLUME_STEP_DB)
	assert_float(Audio.grind_player.volume_db).is_equal_approx(Audio.GRIND_FULL_DB, Ambience.VOLUME_STEP_DB)
	assert_float(Audio.creak_player.volume_db).is_equal_approx(Audio.CREAK_FULL_DB, Ambience.VOLUME_STEP_DB)

func test_thunder_keeps_its_level_over_the_quiet_bed() -> void:
	var ambient := AudioServer.get_bus_index(Audio.AMBIENT_BUS)
	var level := AudioServer.get_bus_volume_db(ambient)
	_run(4.0, 0.95)
	assert_float(AudioServer.get_bus_volume_db(ambient)).is_equal(level)

func test_a_fading_bed_is_written_by_the_step_at_high_frame_rates() -> void:
	var changed := {}
	var was := _bed()
	for part: String in was:
		changed[part] = 0
	Ambience.at_terminal = true
	for frame in 1200:
		_run(1.0 / 600.0, -1.0, 1.0 / 600.0)
		var now := _bed()
		for part: String in now:
			changed[part] += int(now[part] != was[part])
		was = now
	var steps := absf(Ambience.BED_TERMINAL_DB) / Ambience.VOLUME_STEP_DB
	for part: String in changed:
		assert_int(changed[part]).override_failure_message("%s: %d writes" % [part, changed[part]]).is_between(4, int(steps) + 2)
