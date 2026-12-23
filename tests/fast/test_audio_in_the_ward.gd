extends GameSuite
# The Audio autoload hearing the real ward: the fisher's footsteps ashore, the barge's engine and the winch
# while reeling. The ward never calls Audio for these; Audio finds the Walker and the Barge as they arrive.

var ward: Ward

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func after_test() -> void:
	Audio.clear_cue_history()
	super()

# Fishing from the bow at the canal with a fish on the line ten metres out, as if it had just been hooked
func _hook_a_fish_out_in_the_canal() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.start_fishing()
	var session: FishingSession = ward.active_reel().session
	session.state = FishingSession.State.REELING
	session.cast_distance = 10.0
	session.distance = 10.0

# A frame holding A to reel
func _reel_a_frame() -> void:
	ward.mode_controllers[Ward.Mode.FISH].process(1.0 / 60.0, WardInput.for_frame(true, true))

func test_the_wards_barge_runs_the_engine_and_water() -> void:
	assert_object(Audio.tracked_barge).is_same(ward.barge)
	assert_bool(Audio.engine_player.playing).is_true()
	assert_bool(Audio.water_player.playing).is_true()

func test_the_fisher_steps_ashore_with_footsteps() -> void:
	ward.walker.stepped.emit()
	assert_array(Audio.cue_history).contains(["footstep"])

func test_reeling_a_fish_in_turns_the_winch() -> void:
	_hook_a_fish_out_in_the_canal()
	_reel_a_frame()
	assert_bool(Audio.winch_player.playing).is_true()

func test_the_winch_stops_once_the_catch_is_landed() -> void:
	_hook_a_fish_out_in_the_canal()
	_reel_a_frame()
	ward.active_reel().session.state = FishingSession.State.CAUGHT
	_reel_a_frame()
	for frame in 10:
		Audio._process(0.2)
	assert_bool(Audio.winch_player.playing).is_false()

func test_running_the_barge_into_a_quay_bumps_the_hull() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.heading = 0.0
	Audio.clear_cue_history()
	for frame in 600:
		Helmsman.sail(ward.barge, Vector2(0, -1), 1.0 / 60.0)
		if "hull_bump" in Audio.cue_history:
			break
	assert_array(Audio.cue_history).contains(["hull_bump"])

func test_nudging_along_a_quay_does_not_keep_bumping() -> void:
	ward._start_game(true)
	ward.barge.position = Vector3(30, 0, -46)
	for frame in 600:
		Helmsman.sail(ward.barge, Vector2(0, -1), 1.0 / 60.0)
	Audio.clear_cue_history()
	for frame in 120:
		Helmsman.sail(ward.barge, Vector2(0, -1), 1.0 / 60.0)
	assert_array(Audio.cue_history).not_contains(["hull_bump"])

func test_the_shop_door_sounds_going_in_and_out() -> void:
	ward._start_game(true)
	ward.shore.enter_shop()
	assert_array(Audio.cue_history).contains(["door"])
	Audio.clear_cue_history()
	ward.shore.leave_shop()
	assert_array(Audio.cue_history).contains(["door"])

func test_selling_rings_the_register_and_buying_pays_a_coin() -> void:
	ward._start_game(true)
	GameState.cooler.append({"id": "skyline_mackerel", "weight": 1.0})
	GameState.credits = 500
	RuiMenu.new(ward).choose("sell")
	assert_array(Audio.cue_history).contains(["sell"])
	BaitMenu.new(ward).choose("buy_" + Bait.ORDER[1])
	assert_array(Audio.cue_history).contains(["buy"])
	assert_array(Audio.cue_history).not_contains(["catch_fish"])

func test_a_menu_swishes_open_and_closed() -> void:
	ward._start_game(true)
	Audio.clear_cue_history()
	ward.open_menu(SettingsMenu.new(ward))
	assert_array(Audio.cue_history).contains(["menu_open"])
	ward.close_menu_and_resume()
	assert_array(Audio.cue_history).contains(["menu_close"])

func test_the_rain_follows_the_days_weather_and_where_the_fisher_is() -> void:
	ward._start_game(true)
	await get_tree().process_frame
	assert_float(Ambience.rain).is_equal(Calendar.RAIN[GameState.weather()])
	assert_bool(Ambience.storming).is_equal(GameState.weather() == "storm")
	assert_int(Ambience.place()).is_equal(RainMix.Place.WATER)
	ward.shore.enter_shop()
	assert_int(Ambience.place()).is_equal(RainMix.Place.INDOORS)
	ward.shore.leave_shop()

func test_a_storm_thunders_with_a_rumble_and_a_rumble_in_the_hands() -> void:
	Ambience.thunder = ThunderClock.new(4)
	Ambience.storming = true
	for frame in 600:
		Ambience._process(0.1)
		if "thunder" in Audio.cue_history:
			break
	Ambience.storming = false
	assert_array(Audio.cue_history).contains(["thunder"])

func test_turning_the_ambience_back_up_leaves_the_silent_layers_silent() -> void:
	Ambience.on_water = false
	Ambience.indoors = false
	Ambience.rain_offset_db = GameSettings.volume_offset_db(0)
	Ambience.rain_offset_db = GameSettings.volume_offset_db(1)
	assert_float(Ambience.rain_players.roof.volume_db).is_less_equal(RainMix.SILENT_DB)
	assert_float(Ambience.rain_players.water.volume_db).is_less_equal(RainMix.SILENT_DB)
	Ambience.rain_offset_db = 0.0
	Ambience.on_water = true

func test_settled_rain_leaves_its_players_alone_most_frames() -> void:
	Ambience.rain = 1.0
	for frame in 300:
		Ambience._process_rain(1.0 / 60.0)
	var touched := 0
	for frame in 300:
		var before_gains: Array = Ambience.rain_players.values().map(func(p: AudioStreamPlayer) -> float: return p.volume_db)
		Ambience._process_rain(1.0 / 60.0)
		var after_gains: Array = Ambience.rain_players.values().map(func(p: AudioStreamPlayer) -> float: return p.volume_db)
		if before_gains != after_gains:
			touched += 1
	assert_int(touched).is_less(30)

func test_the_bed_steps_back_only_while_the_terminal_is_open() -> void:
	ward._start_game(true)
	ward.open_terminal()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(Ambience.at_terminal).is_true()
	ward._set_mode(Ward.Mode.ROAM)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(Ambience.at_terminal).is_false()

func test_the_bed_steps_back_as_a_fish_nears_the_boat() -> void:
	_hook_a_fish_out_in_the_canal()
	_reel_a_frame()
	assert_float(Ambience._landing_nearness).is_equal(0.0)
	ward.active_reel().session.distance = 1.0
	_reel_a_frame()
	assert_float(Ambience._landing_nearness).is_equal(1.0)

func test_the_bed_steps_back_as_a_haul_nears_the_surface() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.canal
	GameState.start_night("canal")
	ward.open_terminal("trace")
	var app := ward.terminal.trace_app
	app.tick(1.0 / 60.0, true, true)
	app.dive.haul.depth = app.dive.haul.start_depth * 0.1
	ward.mode_controllers[Ward.Mode.TERMINAL]._play_the_haul(app)
	assert_float(Ambience._landing_nearness).is_equal(1.0)
