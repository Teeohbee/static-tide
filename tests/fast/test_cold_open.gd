extends GameSuite
# A new game's cold open (Phase H4): played once on a new game, never on continue, and skipping it lands where
# watching it does.

const MAX_CUT_FRAMES := 600

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	Ward.cold_open = true
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _wait_for_cut() -> void:
	for frame in 30:
		if ward.fx.is_busy():
			break
		await runner.simulate_frames(1)
	for frame in MAX_CUT_FRAMES:
		if not ward.fx.is_busy():
			break
		await runner.simulate_frames(1)

func _new_game() -> void:
	await _press("act")
	await _press("act")
	await _wait_for_cut()

func _listen_to_rui() -> void:
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_str(ward.dialogue.lines[0].who).is_equal(Story.RUI)
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	await _wait_for_cut()
	await runner.simulate_frames(1)

func _assert_handed_over_at_dusk() -> void:
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_int(GameState.day).is_equal(1)
	assert_float(GameState.hour).is_equal_approx(18.0, 0.05)
	assert_bool(ward.barge.visible).is_true()
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.camera_rig.hold).is_false()
	assert_bool(ward.cold_open_log.visible).is_false()
	assert_bool(GameState.flag("cold_open_seen")).is_true()

func test_the_log_types_in_line_by_line() -> void:
	assert_array(ColdOpen.lines_at(0.5)).is_empty()
	var first: String = ColdOpen.LOG[0][1]
	assert_str(ColdOpen.lines_at(1.0 + 0.25)[0]).is_equal(first.left(10))
	assert_int(ColdOpen.lines_at(ColdOpen.SECONDS).size()).is_equal(ColdOpen.LOG.size())
	for entry: Array in ColdOpen.LOG:
		assert_float(entry[0] + entry[1].length() / ColdOpen.CHARS_PER_SECOND).is_less(ColdOpen.SECONDS)

func test_a_new_game_plays_the_open_and_hands_over_on_ruis_last_line() -> void:
	await _new_game()
	assert_int(ward.mode).is_equal(Ward.Mode.OPEN)
	assert_bool(ward.barge.visible).is_false()
	assert_bool(ward.hud.visible).is_false()
	await runner.simulate_frames(180)
	assert_bool(ward.builder.markers.by_spot.canal.visible).is_false()  # Thirty years ago nobody marked the spots
	assert_str(ward.cold_open_log.shown_text()).contains("TIDEWARDEN")
	await runner.simulate_frames(int(ColdOpen.SECONDS * 60))
	await _wait_for_cut()
	await _listen_to_rui()
	_assert_handed_over_at_dusk()

func test_skipping_lands_where_watching_does() -> void:
	await _new_game()
	await _press("act")  # Too soon to skip
	assert_int(ward.mode).is_equal(Ward.Mode.OPEN)
	await runner.simulate_frames(30)
	await _press("act")
	await _wait_for_cut()
	await _listen_to_rui()
	_assert_handed_over_at_dusk()
	assert_vector(ward.barge.position).is_equal(WardPlaces.BARGE_START)

func test_continue_never_plays_it() -> void:
	GameState.day = 3
	GameState.save()
	ward._open_title()
	await _press("act")
	await _press("act")  # Continue, the first row
	await _wait_for_cut()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.camera_rig.hold).is_false()
