extends GameSuite
# Home's music as it's played, from the title to setting off and back

const STEP := 1.0 / 60.0

var place: Node

func before_test() -> void:
	super()
	place = Node.new()
	add_child(place)

func after_test() -> void:
	for action: String in ["act", "back"]:
		Input.action_release(action)
	place.free()
	Audio.silence()
	Music.stop()
	Zone.back_from_sea = Zone.Back.TITLE
	super()

func _home(fresh := true) -> Home:
	var home := (load(Home.SCENE) as PackedScene).instantiate() as Home
	place.add_child(home)
	home._start_game(fresh)
	return home

func _wait(seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		await get_tree().process_frame

func _until(is_done: Callable, seconds := 40.0) -> void:
	for frame in roundi(seconds / STEP):
		if is_done.call():
			return
		await get_tree().process_frame
	fail("gave up waiting")

func _heard() -> Array:
	return Music._sounding.keys().filter(func(piece: String) -> bool: return (Music._sounding[piece] as Music.Playing).target > 0.0)

func test_the_title_has_its_own_piece_and_it_ends_with_the_title() -> void:
	var home := (load(Home.SCENE) as PackedScene).instantiate() as Home
	place.add_child(home)
	await _wait(0.1)
	assert_array(_heard()).is_equal(["title"])
	home._start_game(false)
	await _wait(1.2)
	assert_bool(Music._sounding.has("title")).is_false()

func test_the_opening_can_be_skipped_at_any_moment_and_lands_on_its_last_chord() -> void:
	Zone.cold_open = true
	var home := _home()
	var opening := home.mode_controllers[Zone.Mode.OPEN] as HomeOpenMode
	for moment: float in [0.4, 4.0, 8.9]:
		home._start_game(true)
		await _until(func() -> bool: return opening.elapsed >= moment)
		assert_array(_heard()).is_equal(["opening"])
		Input.action_press("back")
		await _until(func() -> bool: return opening.is_cut_short)
		Input.action_release("back")
		await _wait(0.4)
		assert_array(Music._sounding.keys()).override_failure_message(str(moment)).is_equal(["opening_end"])
		await _until(func() -> bool: return not home.fx.is_busy())

func test_watched_to_the_end_the_opening_plays_on_by_itself() -> void:
	Zone.cold_open = true
	var home := _home()
	await _until(func() -> bool: return home.mode == Zone.Mode.DIALOGUE)
	assert_array(Music._sounding.keys()).is_equal(["opening"])

func test_setting_off_the_music_is_gone_before_the_night_begins_skipped_or_not() -> void:
	for skips: bool in [false, true]:
		var home := _home()
		await _wait(2.0)
		assert_array(Music._sounding.keys()).is_equal(["home"])
		home.go_hauling()
		await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE)
		if skips:
			Input.action_press("back")
		await _until(func() -> bool: return Music._sounding.is_empty())
		Input.action_release("back")
		assert_object(place.get_child(-1)).is_same(home)
		await _until(func() -> bool: return place.get_child(-1) is NightOut)
		assert_array(Music._sounding.keys()).is_equal(["heading_out"])
		place.get_child(-1).free()

func _layers() -> Array[float]:
	return (Music._sounding.home as Music.Playing).layers

func _layer(file: String) -> int:
	return (Music.PIECES.home[0] + Music.PIECES.home[1]).find(file)

func test_what_an_old_save_has_already_returned_is_in_the_music_from_its_first_note() -> void:
	GameState.treasures = {"soup_pot": Treasures.HOME, "star_globe": Treasures.HOME, "accordion": Treasures.ABOARD, "neon_moon": Treasures.HOME}
	GameState.save()
	_home(false)
	await _until(func() -> bool: return Music._sounding.has("home"))
	var on := range(_layers().size()).filter(func(i: int) -> bool: return _layers()[i] > 0.0)
	assert_array(on).is_equal(["home-evening", "part-rui", "part-ines", "hum-moon"].map(_layer))

func test_a_mended_sign_hums_once_its_lit() -> void:
	var home := _home()
	await _until(func() -> bool: return Music._sounding.has("home"))
	GameState.treasures = {"neon_cat": Treasures.ABOARD}
	home.hand_hex_the_sign("neon_cat")
	await _wait(1.0)
	assert_float(_layers()[_layer("hum-cat")]).is_equal(0.0)
	home.bring_on_dusk()
	await _until(func() -> bool: return home.mode == Zone.Mode.SIGNS)
	await _until(func() -> bool: return home.mode == Zone.Mode.WALK)
	await _wait(1.5)
	assert_float(_layers()[_layer("hum-cat")]).is_equal(1.0)

func test_coming_home_its_quiet_until_shes_moored_and_the_last_bar_is_over_skipped_or_not() -> void:
	for skips: bool in [false, true]:
		GameState.reset()
		GameState.come_home_with([])
		Music.play("homeward_end")
		Zone.back_from_sea = Zone.Back.IN_THE_MORNING
		var home := (load(Home.SCENE) as PackedScene).instantiate() as Home
		place.add_child(home)
		await _until(func() -> bool: return not home.fx.is_busy())
		if skips:
			Input.action_press("back")
		await _until(func() -> bool: return home.mode == Zone.Mode.WALK)
		Input.action_release("back")
		assert_bool(Music._sounding.has("home")).is_false()
		assert_float((Music._sounding.homeward_end as Music.Playing).target).is_equal(1.0)
		Music.stop()
		await _wait(0.1)
		assert_array(Music._sounding.keys()).is_equal(["home"])
		home.free()
		Music.stop()

func test_a_night_given_up_finds_the_music_starting_again() -> void:
	GameState.save()
	Zone.back_from_sea = Zone.Back.AT_DUSK
	place.add_child((load(Home.SCENE) as PackedScene).instantiate())
	await _wait(0.2)
	assert_array(Music._sounding.keys()).is_equal(["home"])

func test_back_on_the_title_only_the_title_plays() -> void:
	var home := _home()
	await _until(func() -> bool: return Music._sounding.has("home"))
	home.go_to_title()
	await _wait(HomeMusic.FALLS_OTHERWISE + 0.1)
	assert_array(Music._sounding.keys()).is_equal(["title"])
