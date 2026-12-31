extends GameSuite
# The mix: dialogue and stings have their own buses, and the music and ambience duck under them

const TONE := 0.1  # The tone the ducking is measured on
const WINDOW := 0.02
const SOUND_LIMIT := 3600000  # Milliseconds of game time, which races ahead of the sound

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
	for bus_name: String in [Music.BUS, Audio.AMBIENT_BUS, Ambience.WEATHER_BUS]:
		assert_array(_duckers(bus_name).keys()).override_failure_message(bus_name).contains_exactly_in_any_order([Audio.VOICE_BUS, Audio.STINGS_BUS])

func test_a_voice_and_everything_found_duck_the_music_about_as_far_as_the_old_chimes_did(_timeout := SOUND_LIMIT) -> void:
	var finds := Audio.CUES.keys().filter(func(cue_name: String) -> bool: return cue_name.begins_with("found_"))
	assert_int(finds.size()).is_equal(13)
	var ducks := await _measure_ducks(finds + ["voice"])
	assert_float(_deepest(ducks["voice 1"])).is_between(11.0, 14.0)
	ducks.erase("voice 1")
	for heard: String in ducks:
		assert_float(_deepest(ducks[heard])).override_failure_message("%s at its deepest: %.1f" % [heard, _deepest(ducks[heard])]).is_between(8.0, 15.0)
		assert_float(_mean(ducks[heard])).override_failure_message("%s on average: %.1f" % [heard, _mean(ducks[heard])]).is_between(4.0, 7.0)

func test_rain_and_hum_play_on_the_weather_bus() -> void:
	assert_str(Ambience.hum_player.bus).is_equal(Ambience.WEATHER_BUS)
	for player: AudioStreamPlayer in Ambience.rain_players.values():
		assert_str(player.bus).is_equal(Ambience.WEATHER_BUS)

func test_a_muted_bus_ducks_nothing() -> void:
	home._start_game(true)
	home.settings.voice = 0
	home.settings.effects = 0
	home.apply_settings()
	assert_dict(_duckers(Music.BUS)).is_empty()
	home.settings.voice = GameSettings.VOLUME_STEPS
	home.settings.effects = GameSettings.VOLUME_STEPS
	home.apply_settings()
	assert_int(_duckers(Music.BUS).size()).is_equal(2)

# How far the music's compressors really pull a steady tone down, in dB every WINDOW seconds, for each sound a cue has.
# Each gets buses of its own, so they can all play at once
func _measure_ducks(cue_names: Array) -> Dictionary:
	var ducks := _duckers(Music.BUS)
	var tone := _tone()
	var captures := {}
	var tones: Array[AudioStreamPlayer] = []
	var cues: Array[AudioStreamPlayer] = []
	var first_bus := AudioServer.bus_count
	var longest := 0.0
	for cue_name: String in cue_names:
		var cue: Dictionary = Audio.CUES[cue_name]
		var streams := Audio.streams_for_cue(cue_name)
		for i in streams.size():
			var key_bus := _add_bus()
			var duck := (ducks[cue.bus] as AudioEffectCompressor).duplicate() as AudioEffectCompressor
			duck.sidechain = key_bus
			var capture := AudioEffectCapture.new()
			capture.buffer_length = 10.0
			tones.append(_play_on(_add_bus([duck, capture]), tone, 0.0))
			tones[-1].play()
			cues.append(_play_on(key_bus, streams[i], cue.volume_db))
			captures["%s %d" % [cue_name, i + 1]] = [capture, streams[i].get_length()]
			longest = maxf(longest, streams[i].get_length())
	var last: AudioEffectCapture = captures.values()[-1][0]
	await _listen(last, 0.3)
	# Held, the mixer starts them all in one block, on the first frame that's kept
	AudioServer.lock()
	for key: String in captures:
		(captures[key][0] as AudioEffectCapture).clear_buffer()
	for player in cues:
		player.play()
	AudioServer.unlock()
	await _listen(last, longest + 0.2)
	var measured := {}
	for key: String in captures:
		measured[key] = _pulled_down(captures[key][0], captures[key][1])
	# The next to measure gets buses of the same names
	for player in tones + cues:
		player.stop()
	while AudioServer.bus_count > first_bus:
		AudioServer.remove_bus(AudioServer.bus_count - 1)
	return measured

func _pulled_down(capture: AudioEffectCapture, seconds: float) -> PackedFloat32Array:
	var levels := PackedFloat32Array()
	var frames := capture.get_buffer(mini(capture.get_frames_available(), int(seconds * AudioServer.get_mix_rate())))
	var window := int(WINDOW * AudioServer.get_mix_rate())
	for start in range(0, frames.size() - window, window):
		var peak := 0.0
		for i in range(start, start + window):
			peak = maxf(peak, absf(frames[i].x))
		levels.append(linear_to_db(TONE) - linear_to_db(maxf(peak, 0.00001)))
	return levels

func _add_bus(effects: Array[AudioEffect] = []) -> String:
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Measure%d" % bus)
	for effect in effects:
		AudioServer.add_bus_effect(bus, effect)
	return AudioServer.get_bus_name(bus)

func _play_on(bus_name: String, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = auto_free(AudioStreamPlayer.new())
	player.stream = stream
	player.volume_db = volume_db
	player.bus = bus_name
	add_child(player)
	return player

func _tone() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(AudioServer.get_mix_rate())
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = int(wav.mix_rate * 0.1)
	var bytes := PackedByteArray()
	# The mixer reads a little past the loop's end, so there has to be more tone there
	var samples := wav.loop_end + 64
	bytes.resize(samples * 2)
	for i in samples:
		bytes.encode_s16(i * 2, int(sin(TAU * 1000.0 * i / wav.mix_rate) * TONE * 32767.0))
	wav.data = bytes
	return wav

# Sound keeps its own time however fast the frames go, so it waits for the sound, and gives up only if that stops
func _listen(capture: AudioEffectCapture, seconds: float) -> void:
	var had := -1
	var give_up := 0
	while capture.get_frames_available() < seconds * AudioServer.get_mix_rate():
		if capture.get_frames_available() != had:
			had = capture.get_frames_available()
			give_up = Time.get_ticks_msec() + 10000
		if Time.get_ticks_msec() > give_up:
			fail("The mixer stopped")
			return
		OS.delay_msec(5)
		await get_tree().process_frame

func _deepest(levels: PackedFloat32Array) -> float:
	return Array(levels).max()

func _mean(levels: PackedFloat32Array) -> float:
	return Array(levels).reduce(func(sum: float, db: float) -> float: return sum + db, 0.0) / levels.size()

func test_voices_route_to_the_voice_bus_and_stings_to_stings() -> void:
	assert_str(Audio.CUES.voice.bus).is_equal(Audio.VOICE_BUS)
	for cue_name: String in ["found_salvage", "found_rui", "found_moon", "drone_drops", "sign_lights"]:
		assert_str(Audio.CUES[cue_name].bus).override_failure_message(cue_name).is_equal(Audio.STINGS_BUS)

func test_what_guides_you_neither_ducks_nor_gets_ducked() -> void:
	var guides := Audio.CUES.keys().filter(func(cue_name: String) -> bool: return cue_name.begins_with("gap_") or cue_name.begins_with("still_") or cue_name == "buoy_bell")
	assert_int(guides.size()).is_equal(7)
	for cue_name: String in guides:
		var bus: String = cue_name if Audio.CUES[cue_name].has("from") else Audio.CUES[cue_name].bus
		while bus != "Master":
			assert_dict(_duckers(bus)).override_failure_message(cue_name).is_empty()
			assert_bool(Audio.DUCK_THRESHOLD_DB.has(bus)).override_failure_message(cue_name).is_false()
			bus = AudioServer.get_bus_send(AudioServer.get_bus_index(bus))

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

func _everything_returned_and_lit() -> void:
	for it: Dictionary in Treasures.all():
		GameState.treasures[it.id] = Treasures.HOME
	GameState.save()

# The loudest the groove gets all the way round, with every sign humming its loudest at once
func test_the_busiest_music_at_home_stays_under_full_volume() -> void:
	var evening := HomeMix.layers(Treasures.ids(Treasures.ITEM), Treasures.ids(Treasures.SIGN), 1.0)
	var with_the_tune := HomeMix.layers(Treasures.ids(Treasures.ITEM), Treasures.ids(Treasures.SIGN), 1.0, true)
	for layers: Array[float] in [evening, with_the_tune]:
		var loudest := 0.0
		var layer := 0
		for files: Array in Music.PIECES.home:
			var together := Music._stream_of(files) as AudioStreamSynchronized
			for i in files.size():
				together.set_sync_stream_volume(i, Music._in_db(layers[layer]))
				layer += 1
			var playback := together.instantiate_playback()
			playback.start(0.0)
			var samples := playback.mix_audio(1.0, int(HomeMusic.ROUND * AudioServer.get_mix_rate())).to_byte_array().to_float32_array()
			samples.sort()
			loudest += maxf(-samples[0], samples[-1])
		assert_int(layer).is_equal(layers.size())
		assert_float(loudest).is_between(0.3, 0.95)

func test_the_busiest_evening_at_home_stays_under_full_volume_with_someone_talking_and_a_tune(_timeout := SOUND_LIMIT) -> void:
	_everything_returned_and_lit()
	home._start_game(false)
	for frame in 30:
		await get_tree().process_frame
	assert_array((Music._sounding.home as Music.Playing).layers).is_equal(HomeMix.layers(Treasures.ids(Treasures.ITEM), Treasures.ids(Treasures.SIGN), 1.0))
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 8.0
	AudioServer.add_bus_effect(0, capture)
	Audio.play_cue("found_pell")
	Audio.play_cue("voice")
	await _listen(capture, 6.0)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	var samples := capture.get_buffer(capture.get_frames_available()).to_byte_array().to_float32_array()
	samples.sort()
	assert_float(maxf(-samples[0], samples[-1])).is_between(0.1, 0.99)

func test_the_nearest_thunder_stays_under_full_volume_wherever_it_falls_in_the_storms_music() -> void:
	const EVERY := 0.1
	const LOUD := 0.5  # Of its peak
	var cue: Dictionary = Audio.CUES.thunder
	var thunders := [-cue.pitch_variation, 0.0, cue.pitch_variation].map(func(off: float) -> PackedVector2Array: return _heard(SoundKit.thunder(), cue.volume_db + Ambience.THUNDER_NEAR_DB, cue.pitch + off))
	var evening := HomeMix.layers(Treasures.ids(Treasures.ITEM), Treasures.ids(Treasures.SIGN), 1.0)
	var pieces := {"heading_out": [RainMix.Place.WATER, [] as Array[float]], "homeward": [RainMix.Place.WATER, NightMusic.homeward_layers(1.0)], "home": [RainMix.Place.STREET, evening]}
	for piece: String in pieces:
		var bed := _piece_in_a_storm(piece, pieces[piece][0], pieces[piece][1])
		for thunder: PackedVector2Array in thunders:
			var peak := _loudest(thunder)
			var loud: Array = range(thunder.size()).filter(func(i: int) -> bool: return absf(thunder[i].x) > peak * LOUD)
			var loudest := 0.0
			for start in range(0, bed.size(), int(EVERY * AudioServer.get_mix_rate())):
				for i: int in loud:
					var together := (bed[(start + i) % bed.size()] + thunder[i]).abs()
					loudest = maxf(loudest, maxf(together.x, together.y))
			assert_float(loudest).override_failure_message("%s: %.3f" % [piece, loudest]).is_between(0.7, 0.999)

# Once round the piece, with the rain at its heaviest
func _piece_in_a_storm(piece: String, place: RainMix.Place, layers: Array[float]) -> PackedVector2Array:
	var parts: Array[PackedVector2Array] = []
	var layer := 0
	for files: Array in Music.PIECES[piece]:
		var stream := Music._stream_of(files)
		var together := stream as AudioStreamSynchronized
		if together != null:
			for i in files.size():
				together.set_sync_stream_volume(i, Music._in_db(layers[layer]))
				layer += 1
		parts.append(_heard(stream, 0.0))
	assert_int(layer).is_equal(layers.size())
	var rain := RainMix.layers_db(Calendar.RAIN.storm, place)
	for part: String in rain:
		if rain[part] > RainMix.SILENT_DB:
			parts.append(_heard(SoundKit.rain_loop(part), rain[part] + Ambience.RAIN_DB + (Ambience.GUST_DB if part == "heavy" else 0.0)))
	var bed := parts[0]
	for part: PackedVector2Array in parts.slice(1):
		for i in bed.size():
			bed[i] += part[i % part.size()]
	return bed

func _heard(stream: AudioStream, volume_db: float, pitch := 1.0) -> PackedVector2Array:
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var frames := playback.mix_audio(pitch, int(stream.get_length() / pitch * AudioServer.get_mix_rate()))
	var loud := db_to_linear(volume_db)
	for i in frames.size():
		frames[i] *= loud
	return frames

func _loudest(frames: PackedVector2Array) -> float:
	var loudest := 0.0
	for frame in frames:
		loudest = maxf(loudest, maxf(absf(frame.x), absf(frame.y)))
	return loudest
