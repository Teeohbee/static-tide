extends GameSuite
# The night's music as the night is played, and that none of it outlasts the night

const STEP := 1.0 / 60.0

var place: Node
var out: NightOut

func before_test() -> void:
	super()
	if is_instance_valid(out):
		out.cast_off("clear")
		return
	place = Node.new()
	add_child(place)
	out = (load(NightOut.SCENE) as PackedScene).instantiate()
	place.add_child(out)
	while out.fx.is_busy():
		await get_tree().process_frame

func after_test() -> void:
	get_tree().paused = false
	if is_instance_valid(out) and not out.leaving and not out.is_queued_for_deletion():
		out.menu.close()
		out._leave_the_console()
		out._stowed = 0
	else:
		out = null
		place.free()
	Audio.silence()
	Music.stop()
	Zone.back_from_sea = Zone.Back.TITLE
	super()

func after() -> void:
	if is_instance_valid(place):
		place.free()
	await super()

func _wait(seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		await get_tree().process_frame

func _until(is_done: Callable) -> void:
	for frame in 1500:
		if is_done.call():
			return
		await get_tree().process_frame
	fail("gave up waiting")

func _heard() -> Array:
	return Music._sounding.keys().filter(func(piece: String) -> bool: return (Music._sounding[piece] as Music.Playing).players[0].playing)

func _assert_none_left() -> void:
	assert_array(Music._sounding.keys()).is_empty()
	assert_array(Music.get_children().filter(func(it: Node) -> bool: return not it.is_queued_for_deletion())).is_empty()
	assert_bool(Music.held).is_false()
	assert_float(Music.hush_db).is_equal(0.0)

func _go_to(at: Vector2) -> void:
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = Vector3.ZERO

func _turn_for_home() -> void:
	_go_to(Vector2(0, -200))
	await _wait(0.1)
	_go_to(Vector2(0, -90))
	await _wait(2.0)

func _to_the_console() -> void:
	_go_to(out.night.lying[0].at)
	out._go_to_the_console()

func _bring_up() -> void:
	_to_the_console()
	await _wait(1.0)
	out.drop.skip()
	await _wait(0.1)
	var haul := out.night.current.haul
	haul.hooked = true
	out._surface(haul)
	await _wait(2.0)

func test_the_night_opens_on_heading_out_with_the_old_score_at_rest() -> void:
	assert_array(_heard()).is_equal(["heading_out"])
	assert_str(Ambience.music_state).is_equal(Score.NONE)
	await _wait(Score.STATE_FADE + 0.5)
	for players: Array in Ambience._voice_sets:
		for player: AudioStreamPlayer in players:
			assert_bool(player.playing).is_false()

func test_the_old_score_goes_quiet_as_she_leaves_home() -> void:
	out.free()
	var home := (load(Home.SCENE) as PackedScene).instantiate() as Home
	place.add_child(home)
	home._start_game(true)
	Music.stop()
	await _wait(0.1)
	assert_str(Ambience.music_state).is_not_equal(Score.NONE)
	home.go_hauling()
	await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE)
	await _wait(0.1)
	assert_str(Ambience.music_state).is_equal(Score.NONE)

func test_skipping_the_way_out_doesnt_leave_the_old_score_under_heading_out() -> void:
	out.free()
	var home := (load(Home.SCENE) as PackedScene).instantiate() as Home
	place.add_child(home)
	home._start_game(true)
	Music.stop()
	Ambience.set_music_state("night")
	await _wait(4.0)
	home.go_hauling()
	await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE)
	await _wait(0.3)
	assert_bool(_is_the_score_playing()).is_true()
	Input.action_press("back")
	await _until(func() -> bool: return place.get_child(-1) is NightOut)
	Input.action_release("back")
	assert_array(_heard()).is_equal(["heading_out"])
	await _wait(0.5)
	assert_bool(_is_the_score_playing()).is_false()

func _is_the_score_playing() -> bool:
	return Ambience._voice_sets.any(func(players: Array) -> bool: return players.any(func(player: AudioStreamPlayer) -> bool: return player.playing))

func test_each_night_has_music_of_its_own() -> void:
	for its_seed: int in [21, 22]:
		out.rng.seed = its_seed
		out.cast_off("clear")
		assert_int(out.music.rng.seed).is_equal(its_seed)

func test_casting_off_again_starts_it_from_the_top_and_only_once() -> void:
	var was := (Music._sounding.heading_out as Music.Playing).players[0]
	out.cast_off("clear")
	assert_array(_heard()).is_equal(["heading_out"])
	assert_object((Music._sounding.heading_out as Music.Playing).players[0]).is_not_same(was)

func test_a_haul_has_the_held_note_and_nothing_else_until_its_up() -> void:
	_to_the_console()
	await _wait(2.0)
	assert_array(_heard()).is_equal(["held"])
	assert_float(Music.hush_db).is_equal(0.0)
	out.drop.skip()
	await _wait(0.1)
	out.night.current.haul.hooked = true
	out.night.current.haul.lift = 30.0
	await _wait(0.1)
	assert_float((Music._sounding.held as Music.Playing).players[0].pitch_scale).is_equal_approx(NightMusic.held_pitches(NightMusic.rise(out.night))[0], Music.PITCH_STEP)
	out._surface(out.night.current.haul)
	await _wait(0.7)
	assert_array(_heard()).is_empty()

func test_leaving_it_drops_the_note() -> void:
	_to_the_console()
	await _wait(2.0)
	out.night.leave()
	out._leave_the_console()
	await _wait(0.7)
	assert_array(_heard()).is_empty()

func test_hauls_one_after_another_never_double_the_note() -> void:
	for haul in 3:
		await _bring_up()
		out._stow()
		await _wait(0.2)
		_to_the_console()
		await _wait(0.2)
		assert_array(_heard()).is_equal(["held"])
		assert_int(Music.get_children().filter(func(it: Node) -> bool: return not it.is_queued_for_deletion()).size()).is_equal(3)
		out.night.leave()
		out._leave_the_console()

func test_homeward_builds_with_the_way_home_and_its_last_bar_rings_into_the_morning() -> void:
	await _turn_for_home()
	assert_array(_heard()).is_equal(["homeward"])
	var playing := Music._sounding.homeward as Music.Playing
	assert_array(playing.layers).is_equal([1.0, 0.0, 0.0])
	_go_to(Vector2(0, -35))
	await _wait(2.0)
	assert_array(playing.layers).is_equal([1.0, 1.0, 1.0])
	_go_to(Vector2(0, -20))
	await _wait(0.1)
	out._tie_up()
	await _wait(2.6)
	assert_array(_heard()).is_equal(["homeward_end"])
	await _until(func() -> bool: return place.get_child(-1) is Home)
	await _until(func() -> bool: return (place.get_child(-1) as Home).mode != Zone.Mode.PASSAGE)
	await _wait(0.1)
	assert_array(_heard()).is_equal(["homeward_end"])
	assert_str(Ambience.music_state).is_equal(Score.NONE)
	Music.stop()
	await _wait(0.1)
	assert_str(Ambience.music_state).is_not_equal(Score.NONE)
	_assert_none_left()

func test_an_empty_night_that_barely_left_ends_with_nothing_playing() -> void:
	_go_to(Vector2(0, -60))
	await _wait(0.1)
	_go_to(Vector2(0, -20))
	await _wait(0.1)
	out._tie_up()
	await _wait(2.0)
	_assert_none_left()

func test_tying_up_straight_after_a_haul_leaves_no_homeward_waiting() -> void:
	await _turn_for_home()
	await _bring_up()
	out._stow()
	_go_to(Vector2(0, -20))
	await _wait(0.1)
	out._tie_up()
	await _until(func() -> bool: return place.get_child(-1) is Home)
	assert_array(Music._sounding.keys()).is_equal(["homeward_end"])

func test_a_pause_menu_holds_the_music_and_it_carries_on_after() -> void:
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	assert_array(_heard()).is_empty()
	out.close_menu_and_resume()
	await _wait(0.1)
	assert_array(_heard()).is_equal(["heading_out"])

func test_the_game_going_away_holds_it_too() -> void:
	out.focus_pause.hold()
	await _wait(0.1)
	assert_array(_heard()).is_empty()
	out.focus_pause._resume()
	await _wait(0.1)
	assert_array(_heard()).is_equal(["heading_out"])

func test_the_last_bar_waits_for_homewards_beat() -> void:
	await _turn_for_home()
	_go_to(Vector2(0, -20))
	await _wait(0.1)
	AudioServer.lock()
	var at := (Music._sounding.homeward as Music.Playing).players[0].get_playback_position()
	out._tie_up()
	out._play_the_music(0.0)
	var starts_in := Music._next_in
	AudioServer.unlock()
	assert_str(Music._next).is_equal("homeward_end")
	assert_float(starts_in).is_equal_approx(NightMusic.BEAT - fposmod(at, NightMusic.BEAT), 0.001)

func test_a_night_gone_as_soon_as_shes_tied_up_leaves_only_the_last_bar() -> void:
	await _turn_for_home()
	_go_to(Vector2(0, -20))
	await _wait(0.1)
	out._tie_up()
	out._play_the_music(0.0)
	out.free()
	await _wait(NightMusic.BEAT + NightMusic.FALLS_OTHERWISE + 0.2)
	assert_array(Music._sounding.keys()).is_equal(["homeward_end"])

func test_a_night_gone_mid_homeward_leaves_nothing() -> void:
	await _turn_for_home()
	out.free()
	await _wait(NightMusic.FALLS_OTHERWISE + 0.2)
	_assert_none_left()

func test_giving_up_ends_it_without_another_note() -> void:
	await _turn_for_home()
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	out.current_menu.choose("give_up")
	for frame in 1200:
		assert_array(_heard()).is_empty()
		if place.get_child(-1) is Home:
			break
		await get_tree().process_frame
	assert_object(place.get_child(-1) as Home).is_not_null()
	await get_tree().process_frame
	_assert_none_left()

func test_a_night_that_just_goes_takes_its_music_with_it() -> void:
	await _turn_for_home()
	_to_the_console()
	await _wait(2.0)
	out.queue_free()
	await _wait(NightMusic.FALLS_OTHERWISE + 0.2)
	_assert_none_left()

func test_a_night_gone_beside_still_water_leaves_the_music_unhushed() -> void:
	_go_to(out.night.lying[0].at)
	await _wait(0.5)
	assert_float(Music.hush_db).is_less(0.0)
	out.free()
	await _wait(NightMusic.FALLS_OTHERWISE + 0.2)
	_assert_none_left()

func test_the_music_drops_back_beside_still_water() -> void:
	_go_to(out.night.lying[0].at)
	await _wait(2.5)
	assert_float((Music._sounding.heading_out as Music.Playing).players[0].volume_db).is_equal_approx(NightMusic.HUSHED_DB.heading_out, Music.STEP_DB)

func test_the_music_setting_turns_all_of_it_off_and_back_on() -> void:
	var bus := AudioServer.get_bus_index(Music.BUS)
	out.settings.music = 0
	out.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(bus)).is_less(-70.0)
	out.settings.music = GameSettings.VOLUME_STEPS
	out.apply_settings()
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal(0.0)

func test_the_music_takes_nothing_from_the_nights_own_chances() -> void:
	out.rng.seed = 21
	out.cast_off("clear")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	HaulNight.new(rng, out.places.deal(rng, HaulNight.THINGS, GameState.is_first_night()), NightDeal.deal(rng, HaulNight.THINGS, GameState.treasures, GameState.is_first_night(), GameState.kinds))
	assert_int(out.rng.state).is_equal(rng.state)
	await _wait(1.0)
	assert_int(out.rng.state).is_equal(rng.state)
