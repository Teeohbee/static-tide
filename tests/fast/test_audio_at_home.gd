extends GameSuite
# The Audio autoload hearing Home: your footsteps and the tug. Home never calls Audio for these; Audio finds the Walker
# and the Barge as they arrive.

var home: Home

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)

func after_test() -> void:
	Audio.clear_cue_history()
	super()

func test_tied_up_she_is_silent() -> void:
	assert_object(Audio.tracked_barge).is_same(home.barge)
	for frame in 5:
		await get_tree().process_frame
	assert_bool(Audio.engine_player.playing).is_false()
	assert_bool(Audio.water_player.playing).is_false()

func test_you_walk_with_footsteps() -> void:
	home.walker.stepped.emit()
	assert_array(Audio.cue_history).contains(["footstep"])

func test_a_knock_to_the_tug_bumps_the_hull() -> void:
	home.barge.bumped.emit(0.5, home.barge.position)
	assert_array(Audio.cue_history).contains(["hull_bump"])

func test_selling_rings_the_register_and_buying_pays_a_coin() -> void:
	home._start_game(true)
	GameState.haul = [{"name": SalvageThing.records()[0].name, "worth": 20, "fetched": 10, "condition": 0.5}]
	GameState.credits = 1000
	home.open_menu(home.local_menu("hex"))
	home.current_menu.choose("sell_haul")
	assert_array(Audio.cue_history).contains(["sell"])
	home.open_menu(ShopMenu.new(home, "hex"))
	home.current_menu.choose("buy:engine")
	assert_array(Audio.cue_history).contains(["buy"])

func test_a_menu_swishes_open_and_closed() -> void:
	home._start_game(true)
	Audio.clear_cue_history()
	home.open_menu(SettingsMenu.new(home))
	assert_array(Audio.cue_history).contains(["menu_open"])
	home.close_menu_and_resume()
	assert_array(Audio.cue_history).contains(["menu_close"])

func test_the_rain_follows_the_days_weather_and_where_you_are() -> void:
	home._start_game(true)
	await get_tree().process_frame
	assert_float(Ambience.rain).is_equal(Calendar.RAIN[GameState.weather()])
	assert_bool(Ambience.storming).is_equal(GameState.weather() == "storm")
	assert_int(Ambience.place()).is_equal(RainMix.Place.STREET)
	home.rest()
	assert_int(Ambience.place()).is_equal(RainMix.Place.INDOORS)
	for frame in 600:
		await get_tree().process_frame
	assert_int(Ambience.place()).is_equal(RainMix.Place.STREET)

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
