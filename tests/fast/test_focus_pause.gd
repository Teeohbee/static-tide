extends GameSuite
# Losing focus (the Steam overlay, a suspend) holds the game still until a fresh press brings it back.

var runner: GdUnitSceneRunner
var home: Home

func before_test() -> void:
	super()
	runner = scene_runner(Home.SCENE)
	home = runner.scene()

func after_test() -> void:
	home.get_tree().paused = false

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _start_new_game() -> void:
	await _press("act")
	await _press("act")
	for frame in 600:
		if home.mode == Zone.Mode.WALK and not home.fx.is_busy():
			break
		await runner.simulate_frames(1)
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

const LONG_LINE := "The tide's turning, and there's weather behind it, so mind how you go out there, and mind you come back again."

func _mid_sentence() -> void:
	await _start_new_game()
	home.play_dialogue([{"who": HomeTalk.name_of("rui"), "text": LONG_LINE}, {"who": HomeTalk.name_of("rui"), "text": "Off you go."}], home._resume_free)
	await runner.simulate_frames(10)
	assert_bool(home.dialogue.is_typing()).is_true()

func _lose_focus() -> void:
	home.focus_pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await runner.simulate_frames(2)

func _get_focus_back() -> void:
	home.focus_pause.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await runner.simulate_frames(2)

func test_losing_focus_mid_sentence_holds_it_where_it_was() -> void:
	await _mid_sentence()
	await _lose_focus()
	var typed := home.dialogue.text_label.visible_characters
	var tug := home.barge.hull.global_transform
	await runner.simulate_frames(60)
	assert_bool(home.get_tree().paused).is_true()
	assert_bool(home.focus_pause.visible).is_true()
	assert_int(home.dialogue.text_label.visible_characters).is_equal(typed)
	assert_that(home.barge.hull.global_transform).is_equal(tug)

func test_coming_back_waits_behind_the_card_for_a_press() -> void:
	await _mid_sentence()
	await _lose_focus()
	await _get_focus_back()
	await runner.simulate_frames(30)
	assert_bool(home.get_tree().paused).is_true()
	assert_bool(home.focus_pause.visible).is_true()
	await _press("act")
	assert_bool(home.get_tree().paused).is_false()
	assert_bool(home.focus_pause.visible).is_false()
	assert_int(home.mode).is_equal(Zone.Mode.DIALOGUE)
	assert_int(home.dialogue.index).is_equal(0)
	assert_bool(home.dialogue.is_typing()).is_true()  # The press did nothing else

func test_a_press_held_through_the_overlay_does_not_bring_it_back() -> void:
	await _mid_sentence()
	runner.simulate_action_press("act")
	await runner.simulate_frames(2)
	await _lose_focus()
	await _get_focus_back()
	runner.simulate_action_release("act")
	await runner.simulate_frames(2)
	assert_bool(home.get_tree().paused).is_true()
	await _press("act")
	assert_bool(home.get_tree().paused).is_false()

func test_pause_also_brings_it_back_without_opening_the_pause_menu() -> void:
	await _mid_sentence()
	await _lose_focus()
	await _press("pause")
	assert_bool(home.get_tree().paused).is_false()
	assert_int(home.mode).is_equal(Zone.Mode.DIALOGUE)

func test_the_title_carries_on_when_focus_goes() -> void:
	assert_int(home.mode).is_equal(Zone.Mode.TITLE)
	await _lose_focus()
	assert_bool(home.get_tree().paused).is_false()
	assert_bool(home.focus_pause.visible).is_false()

func test_losing_focus_while_something_else_holds_the_game_leaves_it_to_that() -> void:
	await _start_new_game()
	home.get_tree().paused = true
	await _lose_focus()
	await _get_focus_back()
	await _press("act")
	assert_bool(home.focus_pause.visible).is_false()
	assert_bool(home.get_tree().paused).is_true()
