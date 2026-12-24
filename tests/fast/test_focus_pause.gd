extends GameSuite
# Losing focus (the Steam overlay, a suspend) holds the game still until a fresh press brings it back.

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()

func after_test() -> void:
	ward.get_tree().paused = false

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _start_new_game() -> void:
	await _press("act")
	await _press("act")
	for frame in 600:
		if ward.mode == Ward.Mode.ROAM and not ward.fx.is_busy():
			break
		if ward.mode == Ward.Mode.HINT:
			ward.mode_controllers[Ward.Mode.HINT].put_away()
		await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func _fighting_a_fish() -> FishingSession:
	await _start_new_game()
	GameState.hour = 12.0
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.velocity = Vector3.ZERO
	await runner.simulate_frames(1)
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)
	for frame in 60:
		await runner.simulate_frames(1)
		if not ward.fx.is_busy():
			break
	var session := ward.active_reel().session
	session.fish = FishDb.get_fish("chrome_carp")
	session.cast_distance = 15.0
	session.distance = 15.0
	ward.barge.show_line(ward.barge.cast_point(15.0))
	session.state = FishingSession.State.BITE
	session.bite_left = session.bite_window
	await _press("act")
	assert_int(session.state).is_equal(FishingSession.State.REELING)
	return session

func _lose_focus() -> void:
	ward.focus_pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await runner.simulate_frames(2)

func _get_focus_back() -> void:
	ward.focus_pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await runner.simulate_frames(2)

func test_losing_focus_in_a_fish_fight_holds_it_where_it_was() -> void:
	var session := await _fighting_a_fish()
	await _lose_focus()
	var hour := GameState.hour
	var tension := session.tension
	var reeling := session.time_reeling
	await runner.simulate_frames(60)
	assert_bool(ward.get_tree().paused).is_true()
	assert_bool(ward.focus_pause.visible).is_true()
	assert_float(GameState.hour).is_equal(hour)
	assert_float(session.tension).is_equal(tension)
	assert_float(session.time_reeling).is_equal(reeling)

func test_coming_back_waits_behind_the_card_for_a_press() -> void:
	var session := await _fighting_a_fish()
	await _lose_focus()
	await _get_focus_back()
	await runner.simulate_frames(30)
	assert_bool(ward.get_tree().paused).is_true()
	assert_bool(ward.focus_pause.visible).is_true()
	await _press("act")
	assert_bool(ward.get_tree().paused).is_false()
	assert_bool(ward.focus_pause.visible).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)
	assert_int(session.state).is_equal(FishingSession.State.REELING)

func test_a_press_held_through_the_overlay_does_not_bring_it_back() -> void:
	await _fighting_a_fish()
	runner.simulate_action_press("act")
	await runner.simulate_frames(2)
	await _lose_focus()
	await _get_focus_back()
	runner.simulate_action_release("act")
	await runner.simulate_frames(2)
	assert_bool(ward.get_tree().paused).is_true()
	await _press("act")
	assert_bool(ward.get_tree().paused).is_false()

func test_pause_also_brings_it_back_without_opening_the_pause_menu() -> void:
	await _fighting_a_fish()
	await _lose_focus()
	await _press("pause")
	assert_bool(ward.get_tree().paused).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)

func test_the_title_carries_on_when_focus_goes() -> void:
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	await _lose_focus()
	assert_bool(ward.get_tree().paused).is_false()
	assert_bool(ward.focus_pause.visible).is_false()

func test_losing_focus_while_something_else_holds_the_game_leaves_it_to_that() -> void:
	await _start_new_game()
	ward.get_tree().paused = true
	await _lose_focus()
	await _get_focus_back()
	await _press("act")
	assert_bool(ward.focus_pause.visible).is_false()
	assert_bool(ward.get_tree().paused).is_true()
