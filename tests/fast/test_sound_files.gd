extends GdUnitTestSuite
# The finished sounds in audio/ (ADR 0020)

const FOLDER := "res://audio/"

func _files(ending: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(ending):
			found.append(file)
	return found

func test_the_credits_and_licences_are_in_every_export() -> void:
	var notices := _files(".md")
	assert_array(notices).contains(["CREDITS.md", "MuseScore_General-LICENSE.md"])
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for section in presets.get_sections():
		if not presets.has_section_key(section, "include_filter"):
			continue
		var included: PackedStringArray = presets.get_value(section, "include_filter").replace(" ", "").split(",")
		for notice in notices:
			assert_bool(Array(included).any(func(filter: String) -> bool: return ("audio/" + notice).match(filter))).override_failure_message(notice).is_true()

func test_every_sound_is_credited() -> void:
	var filters := RegEx.create_from_string("`([^`]+\\.ogg)`")
	var credited := filters.search_all(FileAccess.get_file_as_string(FOLDER + "CREDITS.md"))
	for file in _files(".ogg"):
		assert_bool(credited.any(func(filter: RegExMatch) -> bool: return file.match(filter.get_string(1)))).override_failure_message(file).is_true()

func test_every_file_a_cue_names_exists_and_only_layers_loop() -> void:
	for cue_name: String in Audio.CUES:
		var cue: Dictionary = Audio.CUES[cue_name]
		for key: String in ["files", "layers"]:
			for file: String in cue.get(key, []):
				assert_bool(ResourceLoader.exists(FOLDER + file + ".ogg")).override_failure_message(file).is_true()
				var stream := load(FOLDER + file + ".ogg") as AudioStreamOggVorbis
				assert_bool(stream.loop).override_failure_message("%s in %s" % [file, cue_name]).is_equal(key == "layers")

func test_each_file_is_a_variation_of_its_cue() -> void:
	var streams := Audio.streams_of({"files": ["hull-wash", "hull-laps"]})
	assert_array(streams.map(func(stream: AudioStream) -> String: return stream.resource_path)).is_equal([FOLDER + "hull-wash.ogg", FOLDER + "hull-laps.ogg"])

func test_layers_play_as_one_sound_and_start_silent() -> void:
	var streams := Audio.streams_of({"layers": ["hull-wash", "hull-laps"]})
	assert_int(streams.size()).is_equal(1)
	var together := streams[0] as AudioStreamSynchronized
	assert_int(together.stream_count).is_equal(2)
	for layer in 2:
		assert_float(together.get_sync_stream_volume(layer)).is_equal(Audio.SILENT_DB)

func test_layers_of_one_sound_are_the_same_length() -> void:
	for cue: Dictionary in Audio.CUES.values():
		var lengths := {}
		for file: String in cue.get("layers", []):
			lengths[(load(FOLDER + file + ".ogg") as AudioStream).get_length()] = file
		assert_int(lengths.size()).override_failure_message(str(lengths)).is_less_equal(1)

func test_a_loop_never_takes_a_cue_player() -> void:
	Audio.clear_cue_history()
	Audio.play_cue("engine_rusty")
	assert_array(Audio.cue_history).is_empty()
