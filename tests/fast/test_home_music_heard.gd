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
		await _wait(0.2)
		Music.play("title")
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
