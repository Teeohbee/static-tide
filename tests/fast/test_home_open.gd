extends GameSuite
# A new game's opening at Home: watched or skipped, it hands over at dusk after Rui's hail

const MAX_CUT_FRAMES := 600

var runner: GdUnitSceneRunner
var home: Home

func before_test() -> void:
	super()
	Zone.cold_open = true
	runner = scene_runner(Home.SCENE)
	home = runner.scene()

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _wait_for_cut() -> void:
	for frame in 30:
		if home.fx.is_busy():
			break
		await runner.simulate_frames(1)
	for frame in MAX_CUT_FRAMES:
		if not home.fx.is_busy():
			break
		await runner.simulate_frames(1)

func _new_game() -> void:
	await _press("act")
	await _press("act")
	await _wait_for_cut()

func _hear_rui_out() -> void:
	assert_int(home.mode).is_equal(Zone.Mode.DIALOGUE)
	assert_str(home.dialogue.lines[0].who).is_equal(HomeTalk.name_of("rui"))
	while home.mode == Zone.Mode.DIALOGUE:
		home.dialogue.text_label.visible_characters = -1
		home.dialogue.advance()
	await _wait_for_cut()
	await runner.simulate_frames(1)

func _assert_the_roof_is_yours() -> void:
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_bool(home.camera_rig.hold).is_false()
	assert_bool(home.barge.can_move).is_false()

func test_watching_it_ends_with_the_roof_to_yourself() -> void:
	await _new_game()
	assert_int(home.mode).is_equal(Zone.Mode.OPEN)
	assert_bool(home.hud.visible).is_false()
	assert_str(home.cold_open_log.shown_text()).is_empty()
	await runner.simulate_frames(int(HomeOpenMode.SECONDS * 60) + 10)
	await _wait_for_cut()
	await _hear_rui_out()
	_assert_the_roof_is_yours()

func test_skipping_lands_in_the_same_place() -> void:
	await _new_game()
	await runner.simulate_frames(30)
	await _press("act")
	await _wait_for_cut()
	await _hear_rui_out()
	_assert_the_roof_is_yours()
