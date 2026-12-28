extends GdUnitTestSuite
# What a newcomer asks of the pad reaches the game, one step at a time

const FRAME := 1.0 / 60.0

var _pad := PadSteps.new()

func after_test() -> void:
	_pad.stop()
	Input.flush_buffered_events()

func _run(seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		_pad.tick(FRAME)
	Input.flush_buffered_events()

func test_things_held_together_go_down_together_and_come_up() -> void:
	_pad.ask([{"hold": ["RT", "left stick left"], "seconds": 1.0}])
	_run(0.5)
	assert_float(Input.get_action_strength("throttle")).is_equal_approx(1.0, 0.01)
	assert_float(Input.get_axis("move_left", "move_right")).is_equal_approx(-1.0, 0.01)
	_run(1.0)
	assert_float(Input.get_action_strength("throttle")).is_equal(0.0)
	assert_float(Input.get_axis("move_left", "move_right")).is_equal(0.0)
	assert_bool(_pad.is_busy()).is_false()

func test_two_taps_are_two_presses() -> void:
	_pad.ask([{"hold": "A"}, {"hold": ["a"]}])
	var presses := 0
	var was_down := false
	for i in 90:
		_run(FRAME)
		var is_down := Input.is_action_pressed("act")
		presses += int(is_down and not was_down)
		was_down = is_down
	assert_int(presses).is_equal(2)

func test_stopping_lets_go_at_once() -> void:
	_pad.ask([{"hold": ["A"], "seconds": 5.0}, {"hold": ["B"]}])
	_run(0.5)
	_pad.stop()
	Input.flush_buffered_events()
	assert_bool(Input.is_action_pressed("act")).is_false()
	assert_bool(_pad.is_busy()).is_false()

func test_a_button_that_isnt_there_is_refused_and_the_rest_still_work() -> void:
	_pad.ask([{"hold": ["Space", "A"]}, "nonsense", {"hold": [], "seconds": 99}])
	assert_array(_pad.refused).is_equal(["Space"])
	assert_array(_pad.steps).is_equal([{"hold": ["a"], "seconds": PadSteps.TAP}, {"hold": [], "seconds": PadSteps.LONGEST}])

func test_the_decks_names_work_too() -> void:
	_pad.ask([{"hold": ["R2", "L1"]}])
	assert_array(_pad.steps[0].hold).is_equal(["rt", "lb"])
	assert_array(_pad.refused).is_empty()

@warning_ignore("unused_parameter")
func test_no_presses_at_all_is_harmless(asked: Variant, test_parameters := [[null], ["A"], [{}], [[]]]) -> void:
	_pad.ask(asked)
	assert_bool(_pad.is_busy()).is_false()
