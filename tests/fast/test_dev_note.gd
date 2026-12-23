extends GdUnitTestSuite
# A dev note on disk, and the errors it carries.

var folder := "user://test_devnotes_%d" % OS.get_process_id()

func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(folder)

func after_test() -> void:
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func _picture() -> Image:
	return Image.create_empty(8, 5, false, Image.FORMAT_RGB8)

func _read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(id + ".json")))

func test_a_note_is_saved_new_with_its_picture_and_where_it_was_taken() -> void:
	var id := DevNote.save(folder, "The lamp \"floats\"\nby the stall", _picture(), {"mode": "WALK"})
	var note := _read(id)
	assert_str(note.status).is_equal("new")
	assert_str(note.note).is_equal("The lamp \"floats\"\nby the stall")
	assert_str(note.mode).is_equal("WALK")
	assert_vector(Image.load_from_file(folder.path_join(note.screenshot)).get_size()).is_equal(Vector2i(8, 5))

func test_two_notes_in_the_same_second_are_both_kept() -> void:
	var first := DevNote.save(folder, "one", _picture(), {})
	var second := DevNote.save(folder, "two", _picture(), {})
	assert_str(_read(first).note).is_equal("one")
	assert_str(_read(second).note).is_equal("two")

func test_a_note_that_cannot_be_written_says_so() -> void:
	assert_str(DevNote.save("res://project.godot/nowhere", "lost", _picture(), {})).is_empty()

func _report(errors: DevErrorLog, message: String) -> void:
	errors._log_error("f", "a.gd", 1, "code", message, false, Logger.ERROR_TYPE_WARNING, [])

func test_an_error_every_frame_does_not_push_out_the_others() -> void:
	var errors := DevErrorLog.new()
	_report(errors, "once")
	for frame in 100:
		_report(errors, "every frame")
	var recent := errors.recent()
	assert_array(recent.map(func(e: Dictionary) -> String: return e.message)).contains_exactly(["once", "every frame"])
	assert_int(recent[1].times).is_equal(100)
	assert_str(recent[1].kind).is_equal("warning")

func test_only_the_latest_errors_are_kept() -> void:
	var errors := DevErrorLog.new()
	for i in DevErrorLog.KEEP + 5:
		_report(errors, str(i))
	assert_int(errors.recent().size()).is_equal(DevErrorLog.KEEP)
	assert_str(errors.recent()[-1].message).is_equal(str(DevErrorLog.KEEP + 4))
