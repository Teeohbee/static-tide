extends GameSuite
# F1 holds the game for a note, and hands it back exactly as it was.

var runner: GdUnitSceneRunner
var ward: Ward
var notes: DevNotes
var folder := "user://test_devnotes_ward_%d" % OS.get_process_id()

func before_test() -> void:
	super()
	DirAccess.make_dir_recursive_absolute(folder)
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()
	notes = ward.get_node("DevNotes")
	notes.folder = folder
	notes.grab_frame = func() -> Image: return Image.create_empty(8, 5, false, Image.FORMAT_RGB8)

func after_test() -> void:
	ward.get_tree().paused = false
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	super()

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

func _key(key: Key, down: bool, letter := "") -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.unicode = letter.unicode_at(0) if letter != "" else 0
	event.pressed = down
	Input.parse_input_event(event)
	await runner.simulate_frames(2)

func _tap(key: Key, letter := "") -> void:
	await _key(key, true, letter)
	await _key(key, false)

func _saved() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			out.append(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
	return out

func test_a_typed_note_is_saved_with_where_the_player_was() -> void:
	await _start_new_game()
	var at := ward.barge.global_position
	await _tap(KEY_F1)
	await _tap(KEY_W, "w")
	await _tap(KEY_SPACE, " ")
	await _tap(KEY_D, "d")
	await _tap(KEY_ENTER)
	assert_array(_saved()).has_size(1)
	var note := _saved()[0]
	assert_str(note.note).is_equal("w d")
	assert_str(note.mode).is_equal("ROAM")
	assert_str(note.scene).is_equal("res://world/ward.tscn")
	assert_float(note.player_position[0]).is_equal_approx(at.x, 0.01)
	assert_float(note.player_position[2]).is_equal_approx(at.z, 0.01)

func test_nothing_in_the_game_moves_while_a_note_is_written() -> void:
	await _start_new_game()
	await _tap(KEY_F1)
	var at := ward.barge.global_transform
	var hour := GameState.hour
	await _key(KEY_W, true, "w")
	await runner.simulate_frames(60)
	await _key(KEY_W, false)
	assert_that(ward.barge.global_transform).is_equal(at)
	assert_float(GameState.hour).is_equal(hour)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_escape_saves_nothing_and_does_not_open_the_pause_menu() -> void:
	await _start_new_game()
	await _tap(KEY_F1)
	await _tap(KEY_X, "x")
	await _key(KEY_ESCAPE, true)
	assert_bool(notes.writing).is_false()
	assert_bool(ward.get_tree().paused).is_true()
	await _key(KEY_ESCAPE, false)
	await runner.simulate_frames(5)
	assert_bool(ward.get_tree().paused).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_array(_saved()).is_empty()

func test_the_enter_that_sends_does_not_act_in_the_game() -> void:
	await _tap(KEY_F1)
	await _tap(KEY_X, "x")
	await _tap(KEY_ENTER)
	await runner.simulate_frames(5)
	assert_bool(ward.get_tree().paused).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)

func test_an_empty_note_waits_for_some_words() -> void:
	await _tap(KEY_F1)
	await _tap(KEY_ENTER)
	assert_bool(notes.writing).is_true()
	assert_array(_saved()).is_empty()

func test_a_note_that_cannot_be_saved_keeps_its_words() -> void:
	notes.folder = "res://project.godot/nowhere"
	await _tap(KEY_F1)
	await _tap(KEY_X, "x")
	await _tap(KEY_ENTER)
	assert_bool(notes.writing).is_true()
	assert_str(notes.words.text).is_equal("x")

func test_f1_leaves_the_away_card_alone() -> void:
	await _start_new_game()
	ward.focus_pause.hold()
	await _tap(KEY_F1)
	assert_bool(notes.is_open).is_false()
	assert_bool(ward.focus_pause.visible).is_true()
