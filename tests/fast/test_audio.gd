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
	Audio.set_indoors(false)

# Leave nothing sounding when the suite ends (see AudioSettle)
func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())

func test_silence_stops_every_cue_and_loop() -> void:
	Audio.play_cue("bite")
	Audio.reel_winch(1.0, 0.0)
	Audio.silence()
	for player in Audio.cue_players:
		assert_bool(player.playing).is_false()
	assert_bool(Audio.winch_player.playing).is_false()

func test_indoors_the_barge_and_water_drop_away() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	for frame in 10:
		Audio._process(0.5)
	var outdoor_water_db := Audio.water_player.volume_db
	Audio.set_indoors(true)
	for frame in 10:
		Audio._process(0.5)
	assert_float(Audio.water_player.volume_db).is_less(outdoor_water_db - 10.0)

func test_every_cue_has_a_rendered_sound() -> void:
	for cue_name: String in Audio.CUES:
		var variations: Array = Audio.streams_for_cue(cue_name)
		assert_int(variations.size()).override_failure_message("%s has no sound" % cue_name).is_greater(0)
		for stream: AudioStream in variations:
			assert_object(stream).is_not_null()

func test_the_night_haul_has_its_own_sounds() -> void:
	for cue_name: String in ["data_catch", "data_messy", "line_hit", "line_snap"]:
		assert_bool(Audio.CUES.has(cue_name)).override_failure_message(cue_name).is_true()

func test_fishing_has_water_sounds() -> void:
	for cue_name: String in ["cast_plop", "bite_splash", "land_splash", "fish_flop"]:
		assert_bool(Audio.CUES.has(cue_name)).override_failure_message(cue_name).is_true()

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
	for cue_name: String in FORMER_AMBIENCE_CHIMES.slice(0, 8):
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

func test_a_new_cue_leaves_a_paused_one_its_player() -> void:
	Audio.silence()
	Audio.play_cue("found_moon")
	var paused := Audio.last_cue_player
	get_tree().paused = true
	Audio._update_cues(0.0)
	get_tree().paused = false
	assert_bool(paused.stream_paused).is_true()
	for cue_name: String in ["ui_select", "ui_deny", "sell", "buy", "gift", "menu_open", "menu_close"]:
		Audio.play_cue(cue_name)
	var free := Audio.last_cue_player
	free.stop()
	Audio.play_cue("door")
	assert_object(Audio.last_cue_player).is_same(free)
	Audio.silence()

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

# --- Footsteps ---

func test_a_walker_footfall_plays_a_footstep() -> void:
	var walker: Walker = auto_free(Walker.new())
	add_child(walker)
	walker.stepped.emit()
	assert_array(Audio.cue_history).is_equal(["footstep"])

func test_indoors_a_footfall_is_dry() -> void:
	var walker: Walker = auto_free(Walker.new())
	add_child(walker)
	Ambience.indoors = true
	walker.stepped.emit()
	Ambience.indoors = false
	assert_array(Audio.cue_history).is_equal(["footstep_dry"])

func test_a_walker_moved_between_parents_is_hooked_once() -> void:
	var first_parent: Node = auto_free(Node.new())
	var second_parent: Node = auto_free(Node.new())
	add_child(first_parent)
	add_child(second_parent)
	var walker := Walker.new()
	first_parent.add_child(walker)
	first_parent.remove_child(walker)
	second_parent.add_child(walker)
	assert_int(walker.stepped.get_connections().size()).is_equal(1)

# --- Cues with variations, cut short or held ---

func test_the_same_variation_never_plays_twice_running() -> void:
	var last: AudioStream
	for step in 30:
		Audio.clear_cue_history()
		Audio.play_cue("footstep")
		assert_object(Audio.last_cue_player.stream).is_not_same(last)
		last = Audio.last_cue_player.stream

func test_a_cue_cut_short_fades_out_and_leaves_the_rest_alone() -> void:
	Audio.play_cue("thunder")
	var thunder := Audio.last_cue_player
	Audio.play_cue("door")
	var door := Audio.last_cue_player
	var loud := thunder.volume_db
	Audio.stop_cue("thunder")
	assert_bool(Audio.is_cue_playing("thunder")).is_false()
	Audio._process(0.05)
	assert_float(thunder.volume_db).is_between(loud - 20.0, loud - 1.0)
	_hear(0.4)
	assert_bool(thunder.playing).is_false()
	assert_float(door.volume_db).is_equal(Audio.CUES.door.volume_db)

func test_a_cue_played_again_after_being_cut_short_is_at_full_volume() -> void:
	Audio.play_cue("thunder")
	Audio.stop_cue("thunder")
	for player in Audio.cue_players.size():
		Audio.clear_cue_history()
		Audio.play_cue("thunder")
	_hear(0.4)
	for player in Audio.cue_players:
		assert_float(player.volume_db).is_equal(Audio.CUES.thunder.volume_db)

# --- Held loops ---

func test_a_loop_plays_while_its_held_and_stops_by_itself_soon_after() -> void:
	for frame in 30:
		Audio.hold_cue("cable_strain", 0.5, 1.1)
		Audio._process(1.0 / 60.0)
	var held: Audio.HeldLoop = Audio._held["cable_strain"]
	assert_float(held.player.volume_db).is_equal_approx(linear_to_db(0.5), Ambience.VOLUME_STEP_DB)
	assert_float(held.player.pitch_scale).is_equal_approx(1.1, Audio.LOOP_PITCH_STEP)
	assert_float((held.player.stream as AudioStreamSynchronized).get_sync_stream_volume(0)).is_equal(0.0)
	_hear(0.5)
	assert_array(Audio.held_cues()).is_empty()

func test_a_loop_held_at_nothing_never_starts_and_one_turned_down_to_it_stops() -> void:
	Audio.hold_cue("cable_strain", 0.0)
	assert_bool(Audio.is_holding("cable_strain")).is_false()
	for amount: float in [1.0, 0.0]:
		for frame in 30:
			Audio.hold_cue("cable_strain", amount)
			Audio._process(1.0 / 60.0)
		assert_bool(Audio.is_holding("cable_strain")).is_equal(amount > 0.0)

func test_a_held_loop_is_written_by_the_step_not_the_frame() -> void:
	var written := 0
	for frame in 6000:
		Audio.hold_cue("cable_strain", 0.5 + 0.5 * frame / 6000.0)
		var was := (Audio._held["cable_strain"] as Audio.HeldLoop).player.volume_db
		Audio._process(1.0 / 6000.0)
		written += int((Audio._held["cable_strain"] as Audio.HeldLoop).player.volume_db != was)
	assert_int(written).is_less(roundi((linear_to_db(1.0) - Audio.SILENT_DB) / Ambience.VOLUME_STEP_DB) + 2)

func test_silence_stops_held_loops_too() -> void:
	Audio.hold_cue("cable_strain", 1.0)
	Audio.silence()
	assert_array(Audio.held_cues()).is_empty()

# --- The barge's engine and the water ---

func _under_way(share := 1.0) -> Barge:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.velocity = barge.forward() * barge.max_speed * share
	barge.power = 1.0
	return barge

func _hear(seconds: float) -> void:
	for frame in roundi(seconds * 60.0):
		Audio._process(1.0 / 60.0)

func _layers_heard(player: AudioStreamPlayer) -> Array[float]:
	var together := player.stream as AudioStreamSynchronized
	var layers: Array[float] = []
	for layer in together.stream_count:
		layers.append(together.get_sync_stream_volume(layer))
	return layers

func _assert_tug_playing(expected: bool) -> void:
	assert_bool(Audio.engine_player.playing).is_equal(expected)
	assert_bool(Audio.water_player.playing).is_equal(expected)

func test_a_barge_runs_the_engine_and_water_and_they_wind_down_when_she_leaves() -> void:
	var barge := _under_way()
	_hear(0.1)
	_assert_tug_playing(true)
	remove_child(barge)
	assert_object(Audio.tracked_barge).is_null()
	_hear(2.0)
	_assert_tug_playing(false)

func test_the_engine_and_the_wash_follow_her_speed() -> void:
	var barge := _under_way(0.0)
	_hear(3.0)
	assert_float(Audio.engine_player.pitch_scale).is_equal_approx(TugSound.pitch("engine_rusty", 0.0), 0.01)
	assert_array(_layers_heard(Audio.engine_player).map(func(db: float) -> bool: return db > -1.0)).is_equal([true, false, false, false])
	assert_float(_layers_heard(Audio.water_player)[0]).is_less(-30.0)
	barge.velocity = barge.forward() * barge.max_speed
	_hear(3.0)
	assert_float(Audio.engine_player.pitch_scale).is_equal_approx(TugSound.pitch("engine_rusty", 1.0), 0.01)
	assert_array(_layers_heard(Audio.engine_player).map(func(db: float) -> bool: return db > -1.0)).is_equal([false, false, false, true])
	assert_float(_layers_heard(Audio.water_player)[0]).is_greater(-1.0)

func test_tying_up_or_a_menu_stops_her_and_casting_off_starts_her_again() -> void:
	var barge := _under_way()
	for stop: String in ["can_move", "is_held"]:
		_hear(2.0)
		_assert_tug_playing(true)
		barge.set(stop, stop == "is_held")
		_hear(2.0)
		_assert_tug_playing(false)
		barge.set(stop, stop == "can_move")

func test_the_engine_carries_on_from_one_scene_to_the_next() -> void:
	var leaves := _under_way()
	_hear(2.0)
	var loud := Audio.engine_player.volume_db
	remove_child(leaves)
	_under_way()
	_hear(0.1)
	assert_float(Audio.engine_player.volume_db).is_equal(loud)

func test_the_tug_plays_on_the_ambience_bus() -> void:
	for player: AudioStreamPlayer in [Audio.engine_player, Audio.water_player]:
		assert_str(player.bus).is_equal(Audio.AMBIENT_BUS)

# --- The winch ---

func test_reeling_runs_the_winch_and_it_stops_soon_after_reeling_stops() -> void:
	Audio.reel_winch(1.0, 0.5)
	assert_bool(Audio.winch_player.playing).is_true()
	for frame in 10:
		Audio._process(0.2)
	assert_bool(Audio.winch_player.playing).is_false()

func test_the_gears_grind_only_as_the_line_nears_breaking() -> void:
	assert_float(Audio.grind_volume_db(0.3)).is_equal(Audio.SILENT_DB)
	assert_float(Audio.grind_volume_db(0.95)).is_greater(Audio.grind_volume_db(0.7))
	Audio.reel_winch(1.0, 0.95)
	assert_bool(Audio.grind_player.playing).is_true()
	for frame in 10:
		Audio._process(0.2)
	assert_bool(Audio.grind_player.playing).is_false()

func test_the_cable_groans_under_load_and_falls_quiet_after() -> void:
	assert_float(Audio.creak_volume_db(0.1)).is_equal(Audio.SILENT_DB)
	assert_float(Audio.creak_volume_db(0.9)).is_greater(Audio.creak_volume_db(0.5))
	Audio.strain_cable(0.9)
	assert_bool(Audio.creak_player.playing).is_true()
	for frame in 10:
		Audio._process(0.2)
	assert_bool(Audio.creak_player.playing).is_false()

func test_the_winch_turns_faster_the_harder_you_reel() -> void:
	assert_float(Audio.winch_pitch(1.0, 0.0)).is_greater(Audio.winch_pitch(0.2, 0.0))
	assert_float(Audio.winch_pitch(1.0, 1.0)).is_greater(Audio.winch_pitch(1.0, 0.0))

# --- Writes to the mixer ---

const FRAME_RATES := [60, 240, 600]

# Reels flat out for some seconds; returns how many frames changed the winch's volume or pitch
func _reel(frame_rate: int, seconds: float) -> int:
	var changed := 0
	for frame in int(seconds * frame_rate):
		var was := [Audio.winch_player.volume_db, Audio.winch_player.pitch_scale]
		Audio.reel_winch(1.0, 0.0)
		Audio._process(1.0 / frame_rate)
		changed += int(was != [Audio.winch_player.volume_db, Audio.winch_player.pitch_scale])
	return changed

func test_a_gliding_loop_takes_as_long_and_ends_as_loud_at_any_frame_rate() -> void:
	var fade_seconds := (Audio.WINCH_FULL_DB - Audio.SILENT_DB) / Audio.LOOP_FADE_DB_PER_SECOND
	for frame_rate: int in FRAME_RATES:
		Audio.silence()
		_reel(frame_rate, fade_seconds / 2.0)
		assert_float(Audio.winch_player.volume_db).override_failure_message("halfway at %d fps" % frame_rate) \
			.is_equal_approx((Audio.WINCH_FULL_DB + Audio.SILENT_DB) / 2.0, 1.0)
		_reel(frame_rate, fade_seconds)
		assert_float(Audio.winch_player.volume_db).override_failure_message("%d fps" % frame_rate) \
			.is_equal_approx(Audio.WINCH_FULL_DB, Ambience.VOLUME_STEP_DB)
		assert_float(Audio.winch_player.pitch_scale).override_failure_message("%d fps" % frame_rate) \
			.is_equal_approx(Audio.winch_pitch(1.0, 0.0), Audio.LOOP_PITCH_STEP)

func test_a_gliding_loop_is_written_by_the_step_not_the_frame() -> void:
	Audio.silence()
	var steps := (Audio.WINCH_FULL_DB - Audio.SILENT_DB) / Ambience.VOLUME_STEP_DB
	steps += Audio.winch_pitch(1.0, 0.0) / Audio.LOOP_PITCH_STEP
	assert_int(_reel(6000, 1.5)).is_less(int(steps))

func _tug_mix() -> Array:
	if not Audio.engine_player.playing:
		return []
	return [Audio.engine_player.volume_db, Audio.engine_player.pitch_scale, Audio.water_player.volume_db, _layers_heard(Audio.engine_player), _layers_heard(Audio.water_player)]

func test_layers_are_written_by_the_step_not_the_frame() -> void:
	var barge := _under_way(0.0)
	_hear(3.0)
	for frame in 6000:
		barge.velocity = barge.forward() * barge.max_speed * frame / 6000.0
		var was := _layers_heard(Audio.engine_player)
		Audio._process(1.0 / 600.0)
		var now := _layers_heard(Audio.engine_player)
		for layer in now.size():
			if now[layer] != was[layer] and now[layer] > Audio.SILENT_DB:
				assert_float(absf(now[layer] - was[layer])).is_greater_equal(Ambience.VOLUME_STEP_DB - 0.001)

func test_a_loop_whose_target_barely_wavers_is_left_alone() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	var changed := 0
	for frame in 600:
		barge.power = 1.0
		barge.velocity = barge.forward() * barge.max_speed * (0.5 + 0.0009 * sin(frame * 0.3))
		var was := _tug_mix()
		Audio._process(1.0 / 60.0)
		if frame >= 300 and was != _tug_mix():
			changed += 1
	assert_int(changed).is_equal(0)

func test_the_winch_grind_and_cable_fade_to_silence_and_stop_at_any_frame_rate() -> void:
	for frame_rate: int in FRAME_RATES:
		for frame in frame_rate:
			Audio.reel_winch(1.0, 1.0)
			Audio.strain_cable(1.0)
			Audio._process(1.0 / frame_rate)
		for frame in 2 * frame_rate:
			Audio._process(1.0 / frame_rate)
		for player: AudioStreamPlayer in [Audio.winch_player, Audio.grind_player, Audio.creak_player]:
			assert_bool(player.playing).override_failure_message("%d fps" % frame_rate).is_false()
		assert_float(Audio.winch_player.volume_db).is_equal(Audio.SILENT_DB)
		assert_float(Audio.creak_player.volume_db).is_equal(Audio.SILENT_DB)
