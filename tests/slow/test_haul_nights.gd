extends GdUnitTestSuite
# Whole nights at sea, played with a pad's buttons and sticks and nothing else

const LONGEST := 60 * 60 * 15  # Frames

var _sail: Node3D
var _pad: HaulPad

func before_test() -> void:
	_sail = auto_free((load("res://lookdev/night_haul/night_haul.tscn") as PackedScene).instantiate())
	add_child(_sail)
	_sail.rng.seed = 11
	_sail.cast_off()
	_pad = HaulPad.new(SteerPlayer.Skill.AVERAGE, _sail.rng)

func after_test() -> void:
	for which: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B]:
		_pad.button(which, false)
	_pad._stick(0.0)
	_pad._trigger(0.0)
	await get_tree().process_frame

func _play_until(is_done: Callable) -> void:
	for i in LONGEST:
		if is_done.call():
			return
		await get_tree().process_frame
		_pad.play(_sail, 1.0 / 60.0)
	fail("Still at it after %d minutes, in stage %d at %s" % [LONGEST / 3600.0, _sail.night.stage, _sail.at()])

func _is_home() -> bool:
	return _sail.night.stage == HaulNight.Stage.HOME

func test_a_full_hold_comes_home_at_daybreak() -> void:
	await _play_until(_is_home)
	assert_int(_sail.night.results.size()).is_equal(HaulNight.HOLD)
	assert_int(_sail.night.total()).is_greater(0)
	assert_float(_sail.hour).is_greater(29.0)

func test_leaving_one_then_going_home_early_and_out_again() -> void:
	_pad.leaves_first = true
	_pad.takes = 1
	await _play_until(_is_home)
	var night: HaulNight = _sail.night
	assert_int(night.results.size()).is_equal(1)
	assert_int(night.lying.size()).is_equal(HaulNight.THINGS - 1)
	await _play_until(func() -> bool: return _sail.night != night)
	assert_int(_sail.night.stage).is_equal(HaulNight.Stage.SAILING)
	assert_int(_sail.night.results.size()).is_equal(0)
	assert_float(_sail.at().length()).is_less(1.0)
