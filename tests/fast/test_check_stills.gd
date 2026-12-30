extends GdUnitTestSuite
# What tools/render.sh calls a bad still

const CheckStills := preload("res://tools/check_stills.gd")
const SIZE := Vector2i(320, 200)

func _saved(shot: String, light: float, size := SIZE, whose := "window") -> String:
	var picture := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	picture.fill_rect(Rect2i(100, 60, 120, 80), Color(light, light, light))
	var path := ProjectSettings.globalize_path("user://%s.png" % shot)
	picture.save_png(path)
	return "STILL %dx%d %s triangles=1 draws=1 %s" % [size.x, size.y, whose, path]

func _faults(lines: Array) -> Array[String]:
	return CheckStills.faults_in(PackedStringArray(["Godot Engine"] + lines), "320x200")

func test_different_pictures_of_the_right_size_pass() -> void:
	assert_array(_faults([_saved("a", 0.5), _saved("b with a space", 0.6)])).is_empty()

func test_the_same_picture_twice_is_a_frozen_window() -> void:
	assert_array(_faults([_saved("a", 0.5), _saved("b", 0.5)])).contains_exactly(["b.png is the same picture as a.png"])

func test_a_blank_picture() -> void:
	assert_array(_faults([_saved("a", 0.0)])).contains_exactly(["a.png is blank"])

func test_only_the_windows_own_pictures_have_to_be_its_size() -> void:
	assert_array(_faults([_saved("a", 0.5, Vector2i(640, 400))])).contains_exactly(["a.png is 640x400, not 320x200"])
	assert_array(_faults([_saved("a", 0.5, Vector2i(640, 400), "own")])).is_empty()

func test_a_picture_that_was_never_saved() -> void:
	assert_array(_faults(["STILL 320x200 window triangles=1 draws=1 /nowhere/a.png"])).contains_exactly(["a.png wasn't saved"])

func test_an_old_picture_doesnt_stand_in_for_one_that_wasnt_saved() -> void:
	var line := _saved("a", 0.5)
	var saved_at := FileAccess.get_modified_time(line.split(" ", true, 5)[5])
	assert_array(CheckStills.faults_in([line], "320x200", saved_at)).is_empty()
	assert_array(CheckStills.faults_in([line], "320x200", saved_at + 1)).contains_exactly(["a.png is an old picture: this one wasn't saved"])
