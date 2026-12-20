extends GdUnitTestSuite
# InputGlyphs: which device the player is on, the cursor that goes with it, and the pad icon or keycap for each
# prompt button label. Ported from Deadcast's device-switch tests. Each test uses its own fresh InputGlyphs, not
# the autoload, so the game's real device mode is left alone.

const INPUT_GLYPHS_SCRIPT_PATH := "res://ui/input_glyphs.gd"

var input_glyphs: Node

func before_test() -> void:
	input_glyphs = auto_free(load(INPUT_GLYPHS_SCRIPT_PATH).new())

func press_pad_button(button_index: JoyButton) -> void:
	var pad_button_event := InputEventJoypadButton.new()
	pad_button_event.button_index = button_index
	pad_button_event.pressed = true
	input_glyphs.update_mode_from_event(pad_button_event)

func push_left_stick(axis_value: float) -> void:
	var stick_event := InputEventJoypadMotion.new()
	stick_event.axis = JOY_AXIS_LEFT_X
	stick_event.axis_value = axis_value
	input_glyphs.update_mode_from_event(stick_event)

func move_mouse_by(relative_motion: Vector2) -> void:
	var mouse_motion_event := InputEventMouseMotion.new()
	mouse_motion_event.relative = relative_motion
	input_glyphs.update_mode_from_event(mouse_motion_event)

func press_key(physical_keycode: Key) -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = physical_keycode
	key_event.pressed = true
	input_glyphs.update_mode_from_event(key_event)

# Device switching

func test_it_starts_on_the_keyboard_with_no_pad_connected() -> void:
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.KEY)

func test_a_pad_button_switches_to_the_pad_and_says_so() -> void:
	var modes_announced: Array = []
	input_glyphs.device_changed.connect(func(new_mode: int) -> void: modes_announced.append(new_mode))
	press_pad_button(JOY_BUTTON_A)
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.PAD)
	assert_array(modes_announced).is_equal([input_glyphs.Mode.PAD])

func test_staying_on_the_same_device_does_not_announce_again() -> void:
	var modes_announced: Array = []
	input_glyphs.device_changed.connect(func(new_mode: int) -> void: modes_announced.append(new_mode))
	press_pad_button(JOY_BUTTON_A)
	press_pad_button(JOY_BUTTON_B)
	assert_array(modes_announced).has_size(1)

func test_a_firm_stick_push_switches_to_the_pad() -> void:
	push_left_stick(0.8)
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.PAD)

func test_small_stick_drift_does_not_switch() -> void:
	push_left_stick(0.1)
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.KEY)

func test_a_key_press_switches_back_from_the_pad() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	press_key(KEY_SPACE)
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.KEY)

func test_moving_the_mouse_switches_back_from_the_pad() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	move_mouse_by(Vector2(20, 0))
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.KEY)

func test_mouse_jitter_does_not_switch_from_the_pad() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	move_mouse_by(Vector2(1, 1))
	assert_int(input_glyphs.mode).is_equal(input_glyphs.Mode.PAD)

# The cursor

func test_the_cursor_hides_on_a_pad_and_shows_on_a_keyboard() -> void:
	assert_int(input_glyphs.mouse_mode_for(input_glyphs.Mode.PAD)).is_equal(Input.MOUSE_MODE_HIDDEN)
	assert_int(input_glyphs.mouse_mode_for(input_glyphs.Mode.KEY)).is_equal(Input.MOUSE_MODE_VISIBLE)

# Pad icons

func test_there_is_no_pad_icon_on_a_keyboard() -> void:
	assert_object(input_glyphs.pad_icon("A")).is_null()

func test_every_pad_icon_loads() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	for button_label: String in input_glyphs.button_labels_with_pad_icons():
		assert_object(input_glyphs.pad_icon(button_label)) \
			.override_failure_message("%s has no pad icon" % button_label).is_not_null()

func test_the_face_buttons_and_d_pad_have_steam_deck_icons() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	for button_label: String in ["A", "B", "X", "D-PAD"]:
		assert_object(input_glyphs.pad_icon(button_label)) \
			.override_failure_message("%s has no pad icon" % button_label).is_not_null()

# The prompt bar only holds an icon while it draws. Godot's resource cache doesn't keep a texture alive, so if
# nothing else holds it the texture is freed after the draw and the canvas shows a blank square in its place.
func test_a_pad_icon_outlives_the_caller_that_asked_for_it() -> void:
	press_pad_button(JOY_BUTTON_A)
	for button_label: String in input_glyphs.button_labels_with_pad_icons():
		var icon_id := _icon_id_dropping_the_reference(button_label)
		assert_bool(is_instance_id_valid(icon_id)) \
			.override_failure_message("the %s icon was freed once the caller let go" % button_label).is_true()

func _icon_id_dropping_the_reference(button_label: String) -> int:
	return input_glyphs.pad_icon(button_label).get_instance_id()

# On a pad, every action the game binds shows a Steam Deck icon, never a drawn ring with letters in it
func test_every_bound_action_has_a_pad_icon() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	var actions_with_icons := {}
	for button_label: String in input_glyphs.button_labels_with_pad_icons():
		for action_name: String in input_glyphs.ACTIONS_FOR_BUTTON_LABEL.get(button_label, []):
			actions_with_icons[action_name] = true
	for action_name in InputMap.get_actions():
		if String(action_name).begins_with("ui_"):
			continue  # Godot's own, for its built-in controls
		assert_bool(actions_with_icons.has(action_name)) \
			.override_failure_message("%s has no pad icon" % action_name).is_true()

func test_every_prompt_label_has_a_pad_icon() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	for button_label: String in input_glyphs.ACTIONS_FOR_BUTTON_LABEL:
		assert_object(input_glyphs.pad_icon(button_label)) \
			.override_failure_message("%s has no pad icon" % button_label).is_not_null()

func test_a_label_without_an_icon_has_no_pad_icon() -> void:
	input_glyphs.set_mode(input_glyphs.Mode.PAD)
	assert_object(input_glyphs.pad_icon("nope")).is_null()

# Keycaps, read from the project's input map

# The shortest key bound to the action wins, so the keycap stays small; ties go to the key bound first.
func test_keycaps_come_from_the_shortest_key_bound_to_each_action() -> void:
	assert_str(input_glyphs.keycap("A")).is_equal("SPACE")
	assert_str(input_glyphs.keycap("B")).is_equal("B")
	assert_str(input_glyphs.keycap("X")).is_equal("R")
	assert_str(input_glyphs.keycap("Y")).is_equal("L")
	assert_str(input_glyphs.keycap("RT")).is_equal("SHIFT")
	assert_str(input_glyphs.keycap("MENU")).is_equal("ESC")

func test_direction_labels_show_both_keys() -> void:
	assert_str(input_glyphs.keycap("STICK")).is_equal("A/D")
	assert_str(input_glyphs.keycap("← →")).is_equal("A/D")
	assert_str(input_glyphs.keycap("D-PAD")).is_equal("W/S")
	assert_str(input_glyphs.keycap("R-STICK")).is_equal(
		"%s/%s" % [input_glyphs.shortest_key_name_for_action("look_left"), input_glyphs.shortest_key_name_for_action("look_right")])

func test_an_unknown_label_has_no_keycap() -> void:
	assert_str(input_glyphs.keycap("nope")).is_empty()

# The autoload

func test_the_game_runs_input_glyphs_as_an_autoload_after_the_others() -> void:
	var autoloaded_input_glyphs := get_tree().root.get_node_or_null("InputGlyphs")
	assert_object(autoloaded_input_glyphs).is_not_null()
	assert_str(autoloaded_input_glyphs.get_script().resource_path).is_equal(INPUT_GLYPHS_SCRIPT_PATH)
	assert_str(get_tree().root.get_child(0).name).is_equal("Lifecycle")
