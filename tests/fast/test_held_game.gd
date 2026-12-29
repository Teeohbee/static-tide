extends GameSuite
# The game waits for somebody who sees only stills, plays what they press, and tells them what a still can't

const WAIT := {"hold": [], "seconds": 6.0}

var _game: HeldGame

func before_test() -> void:
	super()
	_game = auto_free(HeldGame.new())
	_game.folder = create_temp_dir("held_game_%d" % Time.get_ticks_usec())

func after_test() -> void:
	_game.pad.stop()
	if _game._hands:
		_game._hands.let_go()
	get_tree().paused = false
	Zone.back_from_sea = Zone.Back.TITLE
	super()

func _next_turn() -> Dictionary:
	var path := _game.folder.path_join("turn-%d.json" % (_game.turn + 1))
	while not FileAccess.file_exists(path):
		await get_tree().process_frame
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _press(presses: Array) -> Dictionary:
	var file := FileAccess.open(_game.folder.path_join("press-%d.json" % _game.turn), FileAccess.WRITE)
	file.store_string(JSON.stringify({"presses": presses}))
	file.close()
	return await _next_turn()

func _start() -> void:
	add_child(_game)
	await _next_turn()

func _go_to_sea() -> NightOut:
	SceneSwap.to(_game.here(), NightOut.SCENE)
	get_tree().paused = false
	_game._settle()
	await _next_turn()
	return _game.here() as NightOut

func test_nothing_moves_until_its_answered() -> void:
	await _start()
	var home := _game.here() as Home
	var was := home.title._time
	for i in 5:
		await get_tree().process_frame
	assert_float(home.title._time).is_equal(was)
	await _press([{"hold": ["A"]}])
	assert_bool(home.title.pressed_start).is_true()
	assert_float(home.title._time).is_greater(was)

func test_presses_stop_when_new_words_come_up() -> void:
	await _start()
	var began := _game.log.now
	var turn := await _press([{"hold": ["A"]}, WAIT, {"hold": ["B"]}])
	assert_float(_game.log.now - began).is_less(3.0)
	assert_str(turn.told[0]).contains("new")

func test_an_unknown_button_is_said() -> void:
	await _start()
	var turn := await _press([{"hold": ["Enter"]}])
	assert_str(turn.told[0]).contains("Enter")

func test_a_talk_is_one_still_at_its_last_line_with_the_rest_passed_on() -> void:
	await _start()
	await _press([{"hold": ["A"]}])
	await _press([{"hold": ["A"]}])
	var home := _game.here() as Home
	home.play_dialogue([{"who": "Bo", "text": "First."}, {"who": "Bo", "text": "Last."}], home._resume_free)
	var turn := await _press([])
	assert_array(turn.told).contains(["Bo: \"First.\""]).not_contains(["Bo: \"Last.\""])
	assert_str(home.dialogue.text_label.text).is_equal("Last.")

@warning_ignore("unused_parameter")
func test_hidden_hints_are_neither_seen_nor_stopped_for(hides: bool, test_parameters := [[false], [true]]) -> void:
	_game.hides_hints = hides
	await _start()
	var out := await _go_to_sea()
	assert_float(out.hud.prompts.modulate.a).is_equal(0.0 if hides else 1.0)
	assert_float(out.hud.advice.modulate.a).is_equal(0.0 if hides else 1.0)
	assert_bool("Steer" in _game._words()).is_equal(not hides)

func test_the_buoy_is_caught_flashing_in_every_still() -> void:
	await _start()
	var out := await _go_to_sea()
	for i in 4:
		assert_bool(NightOut.is_flashing(out.look.time)).is_true()
		assert_bool(out._buoy_lamp.visible).is_true()
		await _press([{"hold": [], "seconds": 0.7}])

func test_the_winch_is_worked_for_them_once_they_have_hold_of_it() -> void:
	await _start()
	var out := await _go_to_sea()
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = Vector3.ZERO
	await _press([{"hold": ["A"]}])
	assert_int(out.night.stage).is_equal(HaulNight.Stage.HAULING)
	var turn := await _press([{"hold": ["A"], "seconds": 1.0}])
	assert_int(out.night.stage).is_equal(HaulNight.Stage.UP)
	assert_str(turn.told[0]).contains("winch")
	turn = await _press([{"hold": ["A"]}])
	assert_dict(turn.reached).contains_keys(["out", "lifted"])

func test_a_haul_brought_back_sold_and_followed_by_another_night_is_the_whole_way_round() -> void:
	await _start()
	await _go_to_sea()
	GameState.come_home_with([{"name": "Fan", "treasure": "", "worth": 40, "fetched": 40, "condition": 1.0}])
	Zone.back_from_sea = Zone.Back.IN_THE_MORNING
	SceneSwap.to(_game.here(), Home.SCENE)
	get_tree().paused = false
	_game._settle()
	var turn := await _next_turn()
	assert_dict(turn.reached).contains_keys(["out", "home"]).not_contains_keys(["sold"])
	GameState.sell_haul()
	turn = await _press([])
	assert_dict(turn.reached).contains_keys(["sold"])
	assert_bool(turn.over).is_false()
	SceneSwap.to(_game.here(), NightOut.SCENE)
	turn = await _press([])
	assert_dict(turn.reached).contains_keys(["out_again"])
	assert_bool(turn.over).is_true()

func test_giving_up_a_night_isnt_getting_home() -> void:
	await _start()
	await _go_to_sea()
	Zone.back_from_sea = Zone.Back.AT_DUSK
	SceneSwap.to(_game.here(), Home.SCENE)
	get_tree().paused = false
	_game._settle()
	var turn := await _next_turn()
	assert_dict(turn.reached).not_contains_keys(["home"])

func test_quitting_the_game_is_told_from_a_crash() -> void:
	await _start()
	var left := _game.folder.path_join("left.json")
	assert_bool(FileAccess.file_exists(left)).is_false()
	remove_child(_game)
	assert_bool(FileAccess.file_exists(left)).is_true()
	add_child(_game)
