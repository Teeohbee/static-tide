extends GameSuite
# The mix: dialogue and stings have their own buses, and the music and ambience duck under them

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func _duckers(bus_name: String) -> Dictionary:
	var keys := {}
	var bus := AudioServer.get_bus_index(bus_name)
	for i in AudioServer.get_bus_effect_count(bus):
		var effect := AudioServer.get_bus_effect(bus, i)
		if effect is AudioEffectCompressor and AudioServer.is_bus_effect_enabled(bus, i):
			keys[str(effect.sidechain)] = effect
	return keys

func test_voice_and_stings_have_their_own_buses() -> void:
	for bus_name in [Audio.VOICE_BUS, Audio.STINGS_BUS]:
		assert_int(AudioServer.get_bus_index(bus_name)).override_failure_message(bus_name).is_not_equal(-1)

func test_music_and_ambience_duck_under_voices_and_stings() -> void:
	for bus_name in [Ambience.MUSIC_BUS, Audio.AMBIENT_BUS]:
		var keys := _duckers(bus_name)
		assert_array(keys.keys()).override_failure_message(bus_name).contains_exactly_in_any_order([Audio.VOICE_BUS, Audio.STINGS_BUS])
		for key: String in keys:
			var duck: AudioEffectCompressor = keys[key]
			var loud_db := -6.0
			var reduction := (loud_db - duck.threshold) * (1.0 - 1.0 / duck.ratio)
			assert_float(reduction).override_failure_message("%s by %s" % [bus_name, key]).is_between(6.0, 8.0)

func test_voices_route_to_the_voice_bus_and_stings_to_stings() -> void:
	assert_str(Audio.CUES.voice.bus).is_equal(Audio.VOICE_BUS)
	for cue_name in ["record_sting", "catch_fish", "data_catch", "data_messy", "stamp"]:
		assert_str(Audio.CUES[cue_name].bus).override_failure_message(cue_name).is_equal(Audio.STINGS_BUS)

func test_the_voice_volume_is_a_setting() -> void:
	ward._start_game(true)
	ward.settings.voice = 0
	ward.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.VOICE_BUS))).is_less(-50.0)
	ward.settings.voice = GameSettings.VOLUME_STEPS
	ward.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.VOICE_BUS))).is_equal_approx(0.0, 0.01)

func test_the_settings_menu_steps_the_voice_volume() -> void:
	ward._start_game(true)
	ward.settings.voice = GameSettings.VOLUME_STEPS
	ward.open_menu(SettingsMenu.new(ward))
	ward._on_menu_chosen("voice")
	assert_int(ward.settings.voice).is_equal(0)
