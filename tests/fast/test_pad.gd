extends GdUnitTestSuite
# The simulated pad's presses arrive as the game's own actions

var _pad := Pad.new()

func after_test() -> void:
	_pad.let_go()
	InputRemap.reset()
	Input.flush_buffered_events()

func _sent() -> void:
	Input.flush_buffered_events()

func test_a_push_the_other_way_isnt_lost() -> void:
	for right: float in [-1.0, 1.0, -1.0]:
		_pad.push(right, 0.0)
		_sent()
		assert_float(Input.get_axis("move_left", "move_right")).is_equal_approx(right, 0.01)

func test_a_tap_goes_down_then_up_before_the_next() -> void:
	assert_bool(_pad.tap("act")).is_true()
	_sent()
	assert_bool(Input.is_action_pressed("act")).is_true()
	assert_bool(_pad.tap("act")).is_false()
	_pad.tick(Pad.TAP * 2.0)
	_sent()
	assert_bool(Input.is_action_pressed("act")).is_false()
	_pad.tick(Pad.REST * 2.0)
	assert_bool(_pad.tap("act")).is_true()
