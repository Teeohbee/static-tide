extends GdUnitTestSuite
# The Audio autoload: named cues, the player pool, pitch jitter, the repeat guard and the click every button
# makes. Ported from Deadcast's test_audio. These check the wiring, not what anything sounds like.

# Every sound the old Ambience chimes made, which callers still ask for by name
const FORMER_AMBIENCE_CHIMES: Array[String] = [
	"ui_move", "ui_select", "ui_deny", "blip", "bite", "catch_fish", "data_catch", "lose", "voice",
]

func before_test() -> void:
	Audio.clear_cue_history()

func after_test() -> void:
	Audio.clear_cue_history()

# Leave nothing sounding when the suite ends (see AudioSettle)
func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())

func test_silence_stops_every_cue() -> void:
	Audio.play_cue("bite")
	Audio.silence()
	for player in Audio.cue_players:
		assert_bool(player.playing).is_false()

func test_every_cue_has_a_rendered_sound() -> void:
	for cue_name: String in Audio.CUES:
		var variations: Array = Audio.streams_for_cue(cue_name)
		assert_int(variations.size()).override_failure_message("%s has no sound" % cue_name).is_greater(0)
		for stream: AudioStream in variations:
			assert_object(stream).is_not_null()

func test_every_cue_routes_to_an_existing_bus() -> void:
	for cue_name: String in Audio.CUES:
		var bus_name: String = Audio.CUES[cue_name].bus
		assert_int(AudioServer.get_bus_index(bus_name)).override_failure_message("%s: no bus %s" % [cue_name, bus_name]).is_not_equal(-1)

func test_the_old_ambience_chimes_are_all_cues() -> void:
	for chime_name in FORMER_AMBIENCE_CHIMES:
		assert_bool(Audio.CUES.has(chime_name)).override_failure_message("no cue %s" % chime_name).is_true()

func test_play_cue_records_the_cue() -> void:
	Audio.play_cue("bite")
	assert_array(Audio.cue_history).is_equal(["bite"])

func test_unknown_cue_is_ignored_without_crashing() -> void:
	Audio.play_cue("no_such_cue")
	assert_array(Audio.cue_history).is_empty()

func test_a_repeat_inside_the_guard_window_is_dropped() -> void:
	Audio.play_cue("ui_move")
	Audio.play_cue("ui_move")
	assert_array(Audio.cue_history).is_equal(["ui_move"])

func test_different_cues_at_once_all_play() -> void:
	Audio.play_cue("ui_move")
	Audio.play_cue("ui_select")
	assert_array(Audio.cue_history).is_equal(["ui_move", "ui_select"])

func test_a_repeat_after_the_guard_window_plays_again() -> void:
	Audio.play_cue("ui_move")
	await get_tree().create_timer(Audio.MINIMUM_SECONDS_BETWEEN_REPEATS + 0.05).timeout
	Audio.play_cue("ui_move")
	assert_array(Audio.cue_history).is_equal(["ui_move", "ui_move"])

func test_the_pool_has_eight_players_and_takes_them_in_turn() -> void:
	assert_int(Audio.cue_players.size()).is_equal(8)
	var players_used: Array[AudioStreamPlayer] = []
	for cue_name in FORMER_AMBIENCE_CHIMES.slice(0, 8):
		Audio.play_cue(cue_name)
		players_used.append(Audio.last_cue_player)
	# Eight cues in a row land on eight different players, so none cuts another off
	var distinct_players := {}
	for player in players_used:
		distinct_players[player] = true
	assert_int(distinct_players.size()).is_equal(8)

func test_pitch_jitter_stays_inside_the_cue_variation() -> void:
	var cue: Dictionary = Audio.CUES["voice"]
	var lowest_allowed: float = cue.pitch - cue.pitch_variation
	var highest_allowed: float = cue.pitch + cue.pitch_variation
	var pitches_heard := {}
	# No more plays than the pool holds, so none is cut off (see _take_next_cue_player)
	for attempt in Audio.CUE_PLAYER_COUNT:
		Audio.clear_cue_history()
		Audio.play_cue("voice")
		var pitch := Audio.last_cue_player.pitch_scale
		assert_float(pitch).is_between(lowest_allowed, highest_allowed)
		pitches_heard[snappedf(pitch, 0.0001)] = true
	assert_int(pitches_heard.size()).is_greater(1)

func test_a_new_cue_takes_a_free_player_rather_than_cutting_one_off() -> void:
	Audio.play_cue("ui_move")
	var first_player := Audio.last_cue_player
	Audio.play_cue("ui_select")
	assert_object(Audio.last_cue_player).is_not_same(first_player)
	assert_bool(first_player.playing).is_true()

func test_a_voice_plays_at_the_speakers_pitch() -> void:
	var cue: Dictionary = Audio.CUES["voice"]
	Audio.play_voice(Audio.VOICE_BASE_HZ * 0.5)
	assert_array(Audio.cue_history).is_equal(["voice"])
	assert_float(Audio.last_cue_player.pitch_scale).is_between(0.5 * (cue.pitch - cue.pitch_variation), 0.5 * (cue.pitch + cue.pitch_variation))

func test_pressing_any_button_clicks() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	button.pressed.emit()
	assert_array(Audio.cue_history).is_equal(["ui_select"])

func test_a_button_moved_between_parents_is_hooked_once() -> void:
	var first_parent: Node = auto_free(Node.new())
	var second_parent: Node = auto_free(Node.new())
	add_child(first_parent)
	add_child(second_parent)
	var button := Button.new()
	first_parent.add_child(button)
	first_parent.remove_child(button)
	second_parent.add_child(button)
	# play_cue drops repeats inside a few milliseconds, which would hide a double hook, so count the connections
	assert_int(button.pressed.get_connections().size()).is_equal(1)
