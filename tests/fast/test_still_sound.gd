extends HeardSuite
# The sea going quiet over something, and the bloop when the line can go down

func after_test() -> void:
	super()
	for frame in 90:
		Audio._process(STEP)

# Stopped this far off the first find, with the rest of them nowhere near
func _stop_off(metres: float, speed := 0.0) -> void:
	for it in out.night.lying:
		it.at = Vector2(5000, 5000)
	out.night.lying[0].at = Vector2(-150, 60)
	_sail_to(metres, speed)

func _sail_to(metres: float, speed := 0.0) -> void:
	out.barge.position = Vector3(-150 + metres, 0, 60)
	out.barge.velocity = Vector3(speed, 0, 0)

func test_the_sea_hushes_from_25_metres_and_is_quietest_where_the_line_can_go_down() -> void:
	var hushes: Array[float] = []
	for metres: float in [26.0, 24.0, 15.0, 8.0]:
		_stop_off(metres)
		hushes.append(StillSound.hush(out.night, out.barge.at()))
	assert_float(hushes[0]).is_equal(0.0)
	assert_float(hushes[1]).is_greater(0.0)
	assert_float(hushes[2]).is_greater(hushes[1])
	assert_float(hushes[3]).is_equal(1.0)

func test_with_the_hold_full_the_sea_never_hushes() -> void:
	_stop_off(5.0)
	for i in out.night.hold:
		out.night.results.append({})
	assert_float(StillSound.hush(out.night, out.barge.at())).is_equal(0.0)
	assert_bool(StillSound.new().goes_still(out.night, out.barge.at())).is_false()

func test_near_something_the_water_and_the_rain_drop_and_a_hum_is_left() -> void:
	Ambience.set_weather("drizzle")
	_stop_off(60.0)
	await _wait(3.0)
	var water := Audio.water_player.volume_db
	var rain: float = Ambience.rain_players.light.volume_db
	assert_array(Audio.held_cues()).is_empty()
	_sail_to(5.0)
	await _wait(3.0)
	assert_float(Audio.water_player.volume_db - water).is_equal_approx(Audio.HUSHED_WATER_DB, 1.0)
	assert_float(Ambience.rain_players.light.volume_db - rain).is_equal_approx(Audio.HUSHED_WEATHER_DB, 1.0)
	assert_array(Audio.held_cues()).is_equal(["still_hum"])
	_sail_to(60.0)
	await _wait(3.0)
	assert_float(Audio.water_player.volume_db).is_equal_approx(water, 1.0)
	assert_float(Ambience.rain_players.light.volume_db).is_equal_approx(rain, 1.0)
	assert_array(Audio.held_cues()).is_empty()

func test_it_bloops_once_when_a_will_work_and_the_screen_offers_it() -> void:
	_stop_off(5.0, HaulNight.SLOW + 1.0)
	out.barge.set_process(false)
	await _wait(0.05)
	assert_array(heard).not_contains(["still_ready"])
	_sail_to(5.0)
	await _wait(2.0)
	assert_int(heard.count("still_ready")).is_equal(1)
	assert_array(out.hud.prompts.prompts).contains([["A", "Lower the line"]])

func test_it_bloops_again_only_after_sailing_off_and_coming_back() -> void:
	var still := StillSound.new()
	var bloops: Array[bool] = []
	for metres: float in [8.0, 10.0, 8.0, 12.0, 8.0]:
		_stop_off(metres)
		bloops.append(still.bloops(out.night, out.barge.at(), 0.0))
	assert_array(bloops).is_equal([true, false, false, false, true])

func test_the_screen_says_the_waters_gone_still_once_for_each_thing() -> void:
	_stop_off(24.0)
	await _wait(0.05)
	assert_str(out.hud.advice.text).contains("gone still")
	out.hud.say("Something else")
	_sail_to(60.0)
	await _wait(0.05)
	_sail_to(24.0)
	await _wait(0.05)
	assert_str(out.hud.advice.text).is_equal("Something else")

func test_the_hush_lasts_through_a_haul_and_the_hum_gives_way_to_the_winch() -> void:
	_stop_off(3.0)
	await _wait(1.5)
	out._go_to_the_console()
	await _wait(1.0)
	assert_float(Audio.hushed).is_equal(1.0)
	assert_array(Audio.held_cues()).is_empty()

func test_a_pause_the_game_going_away_or_giving_up_lets_the_sea_back() -> void:
	_stop_off(3.0)
	await _wait(1.5)
	assert_float(Audio.hushed).is_equal(1.0)
	out.open_menu(out.pause_menu())
	await _wait(1.5)
	assert_float(Audio.hushed).is_equal(0.0)
	assert_array(Audio.held_cues()).is_empty()
	out.close_menu_and_resume()
	await _wait(1.5)
	assert_float(Audio.hushed).is_equal(1.0)
	out.focus_pause.hold()
	await _wait(1.5)
	assert_float(Audio.hushed).is_equal(0.0)
	get_tree().paused = false
	await _wait(1.5)
	assert_array(Audio.held_cues()).is_equal(["still_hum"])
	out.queue_free()
	await _wait(1.5)
	assert_float(Audio.hushed).is_equal(0.0)
	assert_array(Audio.held_cues()).is_empty()

func test_hushing_is_written_by_the_step_not_the_frame() -> void:
	_stop_off(60.0)
	await _wait(2.0)
	var writes := 0
	var was := Audio.water_player.volume_db
	for frame in 1200:
		Audio.hush_the_sea(1.0)
		Audio._process(1.0 / 600.0)
		writes += int(Audio.water_player.volume_db != was)
		was = Audio.water_player.volume_db
	assert_int(writes).is_between(10, ceili(absf(Audio.HUSHED_WATER_DB) / Ambience.VOLUME_STEP_DB) + 2)
