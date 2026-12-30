extends GameSuite
# The mix: dialogue and stings have their own buses, and the music and ambience duck under them

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)

func _duckers(bus_name: String) -> Dictionary:
	var keys := {}
	var bus := AudioServer.get_bus_index(bus_name)
	for i in AudioServer.get_bus_effect_count(bus):
		var effect := AudioServer.get_bus_effect(bus, i)
		if effect is AudioEffectCompressor and AudioServer.is_bus_effect_enabled(bus, i):
			keys[str(effect.sidechain)] = effect
	return keys

func test_voice_and_stings_have_their_own_buses() -> void:
	for bus_name: String in [Audio.VOICE_BUS, Audio.STINGS_BUS]:
		assert_int(AudioServer.get_bus_index(bus_name)).override_failure_message(bus_name).is_not_equal(-1)

func test_music_ambience_and_weather_duck_under_voices_and_stings() -> void:
	for bus_name: String in [Ambience.MUSIC_BUS, Audio.AMBIENT_BUS, Ambience.WEATHER_BUS]:
		assert_array(_duckers(bus_name).keys()).override_failure_message(bus_name).contains_exactly_in_any_order([Audio.VOICE_BUS, Audio.STINGS_BUS])

func test_a_voice_and_the_big_stings_duck_the_music_six_to_eight_db() -> void:
	var keys := _duckers(Ambience.MUSIC_BUS)
	assert_float(_reduction(keys[Audio.VOICE_BUS], "voice")).is_between(6.0, 8.0)
	for cue_name: String in ["record_sting", "catch_fish"]:
		assert_float(_reduction(keys[Audio.STINGS_BUS], cue_name)).override_failure_message(cue_name).is_between(6.0, 8.0)
	for cue_name: String in ["data_catch", "data_messy", "stamp"]:
		assert_float(_reduction(keys[Audio.STINGS_BUS], cue_name)).override_failure_message(cue_name).is_between(4.0, 10.0)

func test_rain_and_hum_play_on_the_weather_bus() -> void:
	assert_str(Ambience.hum_player.bus).is_equal(Ambience.WEATHER_BUS)
	for player: AudioStreamPlayer in Ambience.rain_players.values():
		assert_str(player.bus).is_equal(Ambience.WEATHER_BUS)

func test_a_muted_bus_ducks_nothing() -> void:
	home._start_game(true)
	home.settings.voice = 0
	home.settings.effects = 0
	home.apply_settings()
	assert_dict(_duckers(Ambience.MUSIC_BUS)).is_empty()
	home.settings.voice = GameSettings.VOLUME_STEPS
	home.settings.effects = GameSettings.VOLUME_STEPS
	home.apply_settings()
	assert_int(_duckers(Ambience.MUSIC_BUS).size()).is_equal(2)

# How far a cue's loudest moment pulls a ducked bus down
func _reduction(duck: AudioEffectCompressor, cue_name: String) -> float:
	var peak := 0.0
	for stream: AudioStreamWAV in Audio.streams_for_cue(cue_name):
		var data := stream.data
		for i in range(0, data.size() - 1, 2):
			peak = maxf(peak, absf(data.decode_s16(i) / 32768.0))
	var level := linear_to_db(peak) + float(Audio.CUES[cue_name].volume_db)
	return maxf(0.0, level - duck.threshold) * (1.0 - 1.0 / duck.ratio)

func test_voices_route_to_the_voice_bus_and_stings_to_stings() -> void:
	assert_str(Audio.CUES.voice.bus).is_equal(Audio.VOICE_BUS)
	for cue_name: String in ["record_sting", "catch_fish", "data_catch", "data_messy", "stamp"]:
		assert_str(Audio.CUES[cue_name].bus).override_failure_message(cue_name).is_equal(Audio.STINGS_BUS)

func test_the_voice_volume_is_a_setting() -> void:
	home._start_game(true)
	home.settings.voice = 0
	home.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.VOICE_BUS))).is_less(-50.0)
	home.settings.voice = GameSettings.VOLUME_STEPS
	home.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.VOICE_BUS))).is_equal_approx(0.0, 0.01)

func test_the_settings_menu_steps_the_voice_volume() -> void:
	home._start_game(true)
	home.settings.voice = GameSettings.VOLUME_STEPS
	home.open_menu(SettingsMenu.new(home))
	home._on_menu_chosen("voice")
	assert_int(home.settings.voice).is_equal(0)
