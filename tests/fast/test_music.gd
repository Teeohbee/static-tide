extends GdUnitTestSuite
# The Music autoload: one piece at a time, and nothing left on

const HELD: Array[float] = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]

func after_test() -> void:
	get_tree().paused = false
	Music.held = false
	Music.hush_db = 0.0
	Music._hushed_db = 0.0
	Music.stop()

func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())

func _wait(seconds: float) -> void:
	for frame in roundi(seconds * 60.0):
		await get_tree().process_frame

func _heard() -> Array:
	return Music._sounding.keys().filter(func(piece: String) -> bool: return _players(piece)[0].playing)

func _players(piece: String) -> Array[AudioStreamPlayer]:
	return (Music._sounding[piece] as Music.Playing).players

func _all_players() -> Array:
	return Music.get_children().filter(func(it: Node) -> bool: return not it.is_queued_for_deletion())

func test_a_piece_plays_on_the_soundtrack_bus_at_full_strength() -> void:
	Music.play("heading_out")
	assert_array(_heard()).is_equal(["heading_out"])
	assert_float(_players("heading_out")[0].volume_db).is_equal(0.0)
	assert_str(_players("heading_out")[0].bus).is_equal(Music.BUS)

func test_a_new_piece_takes_over_and_the_old_one_goes() -> void:
	Music.play("heading_out")
	Music.play("night_1", 0.0, 0.5)
	assert_array(_heard()).is_equal(["heading_out", "night_1"])
	await _wait(0.7)
	assert_array(_heard()).is_equal(["night_1"])
	assert_int(_all_players().size()).is_equal(1)

func test_asking_for_the_same_piece_again_doesnt_double_or_restart_it() -> void:
	Music.play("night_2")
	var player := _players("night_2")[0]
	await _wait(0.2)
	Music.play("night_2")
	assert_object(_players("night_2")[0]).is_same(player)
	assert_int(_all_players().size()).is_equal(1)

func test_a_piece_called_back_as_it_falls_away_comes_up_again() -> void:
	Music.play("night_2")
	Music.play("", 0.0, 1.0)
	await _wait(0.5)
	Music.play("night_2", 0.5)
	await _wait(1.0)
	assert_array(_heard()).is_equal(["night_2"])
	assert_float(_players("night_2")[0].volume_db).is_equal(0.0)
	assert_int(_all_players().size()).is_equal(1)

func test_stopping_ends_everything_at_once_or_over_some_seconds() -> void:
	Music.play("night_3")
	Music.stop()
	assert_array(_all_players()).is_empty()
	assert_bool(Music.is_sounding()).is_false()
	Music.play("night_3")
	Music.stop(0.5)
	assert_array(_heard()).is_equal(["night_3"])
	await _wait(0.7)
	assert_array(_all_players()).is_empty()

func test_stopping_hurries_what_was_falling_away_and_never_slows_it() -> void:
	Music.play("night_3")
	Music.play("", 0.0, 3.0)
	Music.stop(0.4)
	Music.stop(3.0)
	await _wait(0.5)
	assert_array(_all_players()).is_empty()

func test_the_openings_end_is_the_last_of_the_opening() -> void:
	Music.play("opening_end")
	assert_float(_players("opening_end")[0].get_playback_position()).is_greater_equal(Music.STARTS_AT.opening_end - 0.1)
	assert_float(Music.STARTS_AT.opening_end).is_equal_approx(HomeOpenMode.SECONDS, 0.05)

func test_homeward_waits_where_it_was_while_a_haul_has_the_music() -> void:
	Music.play("homeward", 0.0, 0.0, [1.0, 0.0, 0.0])
	var player := _players("homeward")[0]
	Music.play("held", 0.0, 0.2, HELD)
	await _wait(0.5)
	assert_array(_heard()).is_equal(["held"])
	assert_bool(player.stream_paused).is_true()
	Music.play("homeward", 0.2, 0.2)
	await _wait(0.5)
	assert_array(_heard()).is_equal(["homeward"])
	assert_object(_players("homeward")[0]).is_same(player)
	Music.play("", 0.0, 0.1)
	await _wait(0.3)
	assert_bool(Music.is_sounding()).is_false()
	Music.stop(1.0)
	assert_array(_all_players()).is_empty()

func test_what_falls_away_once_its_forgotten_ends_even_if_it_would_have_waited() -> void:
	Music.play("homeward")
	Music.stop(0.2)
	await _wait(0.4)
	assert_array(_all_players()).is_empty()
	Music.play("homeward")
	Music.play_on_the_beat("homeward_end", 0.9, 0.2)
	Music.forget()
	await _wait(1.3)
	assert_array(Music._sounding.keys()).is_equal(["homeward_end"])

func test_homeward_called_back_after_being_forgotten_starts_from_the_top() -> void:
	Music.play("homeward")
	var was := _players("homeward")[0]
	Music.stop(1.0)
	Music.play("homeward")
	assert_object(_players("homeward")[0]).is_not_same(was)
	assert_str(Music.piece).is_equal("homeward")

func test_a_piece_asked_for_while_held_starts_once_its_let_go() -> void:
	Music.held = true
	Music.play("night_6")
	await _wait(0.2)
	assert_array(_heard()).is_empty()
	Music.held = false
	await _wait(0.1)
	assert_array(_heard()).is_equal(["night_6"])

func test_held_and_paused_music_stops_where_it_is_and_carries_on() -> void:
	Music.play("night_4")
	for on: bool in [true, false]:
		Music.held = on
		get_tree().paused = false
		await _wait(0.1)
		assert_array(_heard()).is_equal([] if on else ["night_4"])
		Music.held = false
		get_tree().paused = on
		await _wait(0.1)
		assert_array(_heard()).is_equal([] if on else ["night_4"])

func test_a_change_asked_for_while_paused_waits_too() -> void:
	Music.play("night_4")
	get_tree().paused = true
	await _wait(0.1)
	Music.play("night_5", 0.0, 0.2)
	await _wait(0.5)
	assert_array(_heard()).is_empty()
	get_tree().paused = false
	await _wait(0.5)
	assert_array(_heard()).is_equal(["night_5"])

func test_on_the_beat_waits_no_longer_than_a_beat() -> void:
	Music.play("homeward", 0.0, 0.0, [1.0, 1.0, 1.0])
	Music.play_on_the_beat("homeward_end", 0.9, 0.2)
	assert_str(Music.piece).is_equal("homeward")
	assert_bool(Music.is_sounding()).is_true()
	await _wait(1.0)
	assert_str(Music.piece).is_equal("homeward_end")
	Music.stop()
	Music.play_on_the_beat("homeward_end", 0.9)
	assert_str(Music.piece).is_equal("homeward_end")

func test_stopping_calls_off_what_was_due_on_the_beat() -> void:
	Music.play("homeward", 0.0, 0.0, [1.0, 1.0, 1.0])
	Music.play_on_the_beat("homeward_end", 0.9, 0.2)
	Music.stop()
	await _wait(1.0)
	assert_array(_all_players()).is_empty()

func test_volumes_are_written_a_step_at_a_time_and_only_on_change() -> void:
	Music.play("homeward", 2.0, 0.0, [0.0, 0.0, 0.0])
	Music.mix([1.0, 0.5, 0.0])
	var player := _players("homeward")[0]
	var together := player.stream as AudioStreamSynchronized
	var was := [player.volume_db, together.get_sync_stream_volume(0), together.get_sync_stream_volume(1)]
	var writes := 0
	for frame in 600:
		await get_tree().process_frame
		var now := [player.volume_db, together.get_sync_stream_volume(0), together.get_sync_stream_volume(1)]
		for i in now.size():
			if now[i] != was[i]:
				writes += 1
				assert_bool(absf(now[i] - was[i]) >= Music.STEP_DB - 0.001 or now[i] == 0.0).is_true()
		was = now
	assert_float(was[0]).is_equal(0.0)
	assert_float(was[1]).is_equal(0.0)
	assert_float(was[2]).is_equal_approx(linear_to_db(0.5), Music.STEP_DB)
	assert_int(writes).is_less(3 * int(60.0 / Music.STEP_DB))
	for frame in 60:
		await get_tree().process_frame
		assert_array([player.volume_db, together.get_sync_stream_volume(0), together.get_sync_stream_volume(1)]).is_equal(was)

func test_hushing_turns_it_down_and_back_up() -> void:
	Music.play("heading_out")
	Music.hush_db = -12.0
	await _wait(1.2)
	assert_float(_players("heading_out")[0].volume_db).is_equal_approx(-12.0, Music.STEP_DB)
	Music.hush_db = 0.0
	await _wait(1.2)
	assert_float(_players("heading_out")[0].volume_db).is_equal(0.0)

func test_each_voice_bends_by_itself() -> void:
	Music.play("held", 0.0, 0.0, HELD)
	Music.mix(HELD, [0.99, 1.0, 1.01])
	var pitches := _players("held").map(func(player: AudioStreamPlayer) -> float: return player.pitch_scale)
	assert_float(pitches[0]).is_less(1.0)
	assert_float(pitches[1]).is_equal(1.0)
	assert_float(pitches[2]).is_greater(1.0)

func test_layers_not_given_are_silent_and_any_too_many_are_ignored() -> void:
	Music.play("homeward", 0.0, 0.0, [1.0])
	Music.mix([1.0, 1.0])
	await _wait(0.1)
	assert_float((_players("homeward")[0].stream as AudioStreamSynchronized).get_sync_stream_volume(2)).is_equal(Music.SILENT_DB)
	Music.play("homeward_end")
	Music.mix([1.0, 1.0, 1.0])
	await _wait(0.1)
	assert_array(_heard()).is_equal(["homeward", "homeward_end"])

func test_every_piece_exists_and_only_what_goes_round_loops() -> void:
	for piece: String in Music.PIECES:
		var streams: Array = Music._streams[piece]
		for voice in streams.size():
			var lengths := {}
			for layer: int in Music.PIECES[piece][voice].size():
				var stream: AudioStreamOggVorbis = streams[voice] if streams[voice] is AudioStreamOggVorbis else (streams[voice] as AudioStreamSynchronized).get_sync_stream(layer)
				lengths["%s %s" % [stream.get_length(), stream.loop_offset]] = true
				assert_bool(stream.loop).override_failure_message(piece).is_equal(piece in ["title", "home", "held", "homeward"])
			assert_int(lengths.size()).override_failure_message(piece).is_equal(1)
