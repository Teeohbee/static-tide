extends GameSuite
# The tug's engine from Home's edge to the sea and back

var place: Node

func before_test() -> void:
	super()
	place = auto_free(Node.new())
	add_child(place)

func after_test() -> void:
	get_tree().paused = false
	Zone.back_from_sea = Zone.Back.TITLE
	Audio.silence()
	super()

func _open(path: String) -> Node:
	var opened := (load(path) as PackedScene).instantiate()
	place.add_child(opened)
	return opened

func _here() -> Node:
	return place.get_child(-1)

func _wait(seconds: float) -> void:
	for frame in roundi(seconds * 60.0):
		await get_tree().process_frame

func _until(is_done: Callable) -> void:
	for frame in 1200:
		if is_done.call():
			return
		await get_tree().process_frame
	fail("gave up waiting")

func _assert_hears(cue: String) -> void:
	assert_bool(Audio.engine_player.playing).override_failure_message("no engine").is_true()
	assert_bool(Audio.water_player.playing).override_failure_message("no water").is_true()
	assert_str(Audio.engine_cue).is_equal(cue)
	assert_float(Audio.engine_player.volume_db).is_greater(-20.0)

func _assert_silent() -> void:
	assert_bool(Audio.engine_player.playing).override_failure_message("engine stuck on").is_false()
	assert_bool(Audio.water_player.playing).override_failure_message("water stuck on").is_false()

func test_buying_an_engine_changes_how_she_leaves_sails_and_comes_alongside() -> void:
	var cues := ["engine_rusty", "engine_diesel", "engine_electric"]
	for bought in cues.size():
		var cue: String = cues[bought]
		Zone.back_from_sea = Zone.Back.TITLE
		var home := _open(Home.SCENE) as Home
		home._start_game(true)
		GameState.credits = 1000
		for tier in bought:
			GameState.buy("engine")
		await _wait(2.0)
		_assert_silent()
		home.go_hauling()
		await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE and home.passing.passage.time > 1.5)
		_assert_hears(cue)
		await _until(func() -> bool: return _here() is NightOut)
		var out := _here() as NightOut
		await _until(func() -> bool: return not out.fx.is_busy())
		_assert_hears(cue)
		out._tie_up()
		await _until(func() -> bool: return _here() is Home)
		_assert_hears(cue)
		var back := _here() as Home
		await _until(func() -> bool: return back.mode == Zone.Mode.WALK)
		await _wait(2.0)
		_assert_silent()
		place.remove_child(back)
		back.queue_free()

# How hard the engine's working, against how fast she's going
func _assert_working(barge: Barge, during: String) -> void:
	var speed := barge.velocity.length() / barge.max_speed
	assert_float(speed).override_failure_message("too slow to tell, " + during).is_greater(0.3)
	assert_float(Audio.tug.revs).override_failure_message("revs %.2f at speed %.2f, %s" % [Audio.tug.revs, speed, during]).is_greater(minf(speed, 1.0) * 0.6)

func test_the_engine_works_from_casting_off_to_coming_alongside() -> void:
	var home := _open(Home.SCENE) as Home
	home._start_game(true)
	home.go_hauling()
	await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE and home.passing.passage.time > 2.5)
	_assert_working(home.barge, "leaving Home")
	var lowest := [1.0]
	await _until(func() -> bool:
		lowest[0] = minf(lowest[0], Audio.tug.revs)
		return _here() is NightOut and not (_here() as NightOut).fx.is_busy())
	assert_float(lowest[0]).override_failure_message("revs fell to %.2f going out" % lowest[0]).is_greater(0.5)
	var out := _here() as NightOut
	Input.action_press("throttle")
	await _wait(3.0)
	assert_float(Audio.tug.revs).override_failure_message("revs %.2f with the throttle held" % Audio.tug.revs).is_greater(0.85)
	Input.action_release("throttle")
	await _wait(1.0)
	assert_float(Audio.tug.revs).is_less(0.4)
	out._tie_up()
	await _until(func() -> bool: return _here() is Home)
	var back := _here() as Home
	await _until(func() -> bool: return back.passing.passage != null and back.passing.passage.time > 1.5)
	_assert_working(back.barge, "coming alongside")

func _sailing() -> NightOut:
	var out := _open(NightOut.SCENE) as NightOut
	await _until(func() -> bool: return not out.fx.is_busy())
	await _wait(1.0)
	_assert_hears("engine_rusty")
	return out

func test_a_menu_out_at_sea_quietens_her_and_closing_it_brings_her_back() -> void:
	var out := await _sailing()
	out.open_menu(out.pause_menu())
	await _wait(2.0)
	_assert_silent()
	out.close_menu_and_resume()
	await _wait(2.0)
	_assert_hears("engine_rusty")

func test_the_game_going_away_quietens_her() -> void:
	var out := await _sailing()
	out.focus_pause.hold()
	await _wait(2.0)
	_assert_silent()
	out.focus_pause._resume()
	await _wait(2.0)
	_assert_hears("engine_rusty")

func test_giving_up_a_night_leaves_nothing_running() -> void:
	var out := await _sailing()
	out.open_menu(out.pause_menu())
	await _wait(0.2)
	out.current_menu.choose("give_up")
	await _until(func() -> bool: return _here() is Home)
	await _wait(2.0)
	_assert_silent()

func test_skipping_the_way_in_leaves_nothing_running() -> void:
	GameState.come_home_with([])
	Zone.back_from_sea = Zone.Back.IN_THE_MORNING
	var home := _open(Home.SCENE) as Home
	await _wait(1.0)
	home.passing.passage.skip()
	await _until(func() -> bool: return home.mode == Zone.Mode.WALK)
	await _wait(2.0)
	_assert_silent()
