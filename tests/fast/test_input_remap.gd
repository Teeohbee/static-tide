extends GdUnitTestSuite

const SCRATCH_PATH := "user://test_remap_settings.cfg"

func after_test() -> void:
	InputRemap.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_PATH))

func test_every_action_in_the_project_is_on_the_controls_page() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down", "look_left", "look_right", "act", "back", "reel",
			"throttle", "astern", "next_target", "pause", "first_person"]:
		assert_bool(InputRemap.ACTIONS.has(action)).override_failure_message(action).is_true()

func test_a_new_key_takes_effect_and_the_old_one_stops() -> void:
	InputRemap.bind_key("first_person", KEY_T)
	assert_int(InputRemap.key("first_person")).is_equal(KEY_T)
	assert_bool(_key_fires(KEY_T, "first_person")).is_true()
	assert_bool(_key_fires(KEY_F, "first_person")).is_false()

func test_a_key_another_action_holds_swaps_with_it() -> void:
	var act_key := InputRemap.key("act")
	InputRemap.bind_key("act", InputRemap.key("back"))
	assert_bool(_key_fires(KEY_BACKSPACE, "act")).is_true()
	assert_bool(_key_fires(KEY_BACKSPACE, "back")).is_false()
	assert_int(InputRemap.key("back")).is_equal(act_key)

func test_a_pad_button_another_action_holds_swaps_with_it() -> void:
	InputRemap.bind_pad("act", JOY_BUTTON_B)
	assert_int(InputRemap.pad_button("act")).is_equal(JOY_BUTTON_B)
	assert_int(InputRemap.pad_button("back")).is_equal(JOY_BUTTON_A)

func test_a_remap_is_saved_and_applies_at_the_next_start() -> void:
	InputRemap.bind_pad("back", JOY_BUTTON_RIGHT_STICK)
	InputRemap.bind_key("next_target", KEY_J)
	var settings := GameSettings.load_from(SCRATCH_PATH)
	settings.bindings = InputRemap.changes()
	settings.save()
	InputRemap.reset()
	assert_int(InputRemap.pad_button("back")).is_equal(JOY_BUTTON_B)
	InputRemap.apply(GameSettings.load_from(SCRATCH_PATH).bindings)
	assert_int(InputRemap.pad_button("back")).is_equal(JOY_BUTTON_RIGHT_STICK)
	assert_int(InputRemap.pad_button("first_person")).is_equal(JOY_BUTTON_B)
	assert_int(InputRemap.key("next_target")).is_equal(KEY_J)

func test_reset_restores_the_projects_map() -> void:
	InputRemap.bind_key("act", KEY_Z)
	InputRemap.bind_pad("pause", JOY_BUTTON_A)
	InputRemap.reset()
	assert_int(InputRemap.key("act")).is_equal(KEY_SPACE)
	assert_int(InputRemap.pad_button("pause")).is_equal(JOY_BUTTON_START)
	assert_dict(InputRemap.changes()).is_empty()

func test_a_prompt_shows_the_pad_button_the_action_is_on_now() -> void:
	assert_str(InputGlyphs.pad_label("A")).is_equal("A")
	InputRemap.bind_pad("act", JOY_BUTTON_B)
	assert_str(InputGlyphs.pad_label("A")).is_equal("B")
	assert_str(InputGlyphs.pad_label("B")).is_equal("A")
	InputRemap.bind_pad("act", JOY_BUTTON_X)
	assert_str(InputGlyphs.pad_label("A")).is_equal("X")
	assert_str(InputGlyphs.pad_label("RT")).is_equal("RT")

func _key_fires(keycode: Key, action: String) -> bool:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	return InputMap.event_is_action(event, action, true)

func test_an_action_with_no_pad_button_cant_take_one_another_action_needs() -> void:
	assert_bool(InputRemap.bind_pad("look_left", JOY_BUTTON_A)).is_false()
	assert_int(InputRemap.pad_button("act")).is_equal(JOY_BUTTON_A)
	assert_int(InputRemap.pad_button("look_left")).is_equal(-1)
	assert_bool(InputRemap.bind_pad("look_left", JOY_BUTTON_LEFT_STICK)).is_true()

func test_a_swap_onto_a_second_key_trades_that_key_only() -> void:
	InputRemap.bind_key("first_person", KEY_ENTER)
	assert_bool(_key_fires(KEY_ENTER, "first_person")).is_true()
	assert_bool(_key_fires(KEY_SPACE, "act")).is_true()
	assert_bool(_key_fires(KEY_F, "act")).is_true()
	assert_bool(_key_fires(KEY_ENTER, "act")).is_false()

func test_a_swapped_second_key_stays_swapped_after_a_restart() -> void:
	InputRemap.bind_key("first_person", KEY_ENTER)
	var saved := InputRemap.changes()
	InputRemap.apply(saved)
	assert_bool(_key_fires(KEY_ENTER, "act")).is_false()
	assert_bool(_key_fires(KEY_F, "act")).is_true()
	assert_bool(_key_fires(KEY_ENTER, "first_person")).is_true()

func test_binding_an_action_to_its_own_second_key_keeps_both() -> void:
	InputRemap.bind_key("act", KEY_ENTER)
	assert_int(InputRemap.key("act")).is_equal(KEY_ENTER)
	assert_bool(_key_fires(KEY_SPACE, "act")).is_true()
	var keys := InputMap.action_get_events("act").filter(func(e: InputEvent) -> bool: return e is InputEventKey)
	assert_int(keys.size()).is_equal(3)

func test_a_prompt_for_an_action_moved_off_the_face_buttons_names_its_button() -> void:
	InputRemap.bind_pad("act", JOY_BUTTON_LEFT_SHOULDER)
	assert_str(InputGlyphs.pad_label("A")).is_equal("LB")

func test_a_button_saved_before_an_action_took_it_keeps_its_old_job() -> void:
	InputRemap.apply({"act": [{"pad": JOY_BUTTON_LEFT_SHOULDER}, {"key": KEY_SPACE}]})
	assert_int(InputRemap.pad_button("act")).is_equal(JOY_BUTTON_LEFT_SHOULDER)
	assert_int(InputRemap.pad_button("next_target")).is_equal(JOY_BUTTON_A)
	InputRemap.reset()

func test_moving_the_dpad_leaves_the_throttle_on_the_keys_it_shares_with_walking() -> void:
	InputRemap.bind_pad("move_up", JOY_BUTTON_LEFT_STICK)
	InputRemap.apply(InputRemap.changes())
	assert_int(InputRemap.key("throttle")).is_equal(KEY_W)
	assert_int(InputRemap.key("move_up")).is_equal(InputRemap.default_key("move_up"))

func test_a_saved_binding_for_an_action_thats_gone_is_ignored() -> void:
	InputRemap.apply({"fish_log": [{"pad": JOY_BUTTON_A}], "rest": [{"key": KEY_SPACE}], "back": [{"pad": JOY_BUTTON_Y}, {"key": KEY_BACKSPACE}]})
	assert_int(InputRemap.pad_button("act")).is_equal(JOY_BUTTON_A)
	assert_int(InputRemap.key("act")).is_equal(KEY_SPACE)
	assert_int(InputRemap.pad_button("back")).is_equal(JOY_BUTTON_Y)
	assert_bool(InputMap.has_action("fish_log")).is_false()
