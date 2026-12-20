extends GdUnitTestSuite
# Rumble is named cues, like sound: Haptics.play("bite"), never a raw Input.start_joy_vibration. These tests swap
# the pad for a recorder and check what reaches it.

var sent: Array = []  # [weak, strong, seconds] for each rumble sent to the pad
var saved_strength: int

func _record(weak: float, strong: float, seconds: float) -> void:
	sent.append([weak, strong, seconds])

func before_test() -> void:
	sent.clear()
	saved_strength = Haptics.strength
	Haptics.strength = 2
	Haptics.send = _record

func after_test() -> void:
	Haptics.release_all()
	Haptics.send = Haptics.send_to_pad
	Haptics.strength = saved_strength

func test_a_cue_rumbles_the_pad() -> void:
	Haptics.play("bite")
	assert_array(sent).has_size(1)
	assert_float(sent[0][0] + sent[0][1]).is_greater(0.0)
	assert_array(Haptics.history).contains(["bite"])

func test_strength_off_sends_nothing() -> void:
	Haptics.strength = 0
	Haptics.play("bite")
	Haptics.hold("strain", 1.0)
	assert_array(sent).is_empty()

func test_stronger_settings_rumble_harder() -> void:
	Haptics.strength = 1
	Haptics.play("hook")
	Haptics.strength = 3
	Haptics.play("hook")
	assert_float(sent[1][1]).is_greater(sent[0][1])

func test_rumble_never_goes_past_full() -> void:
	Haptics.strength = 3
	for cue: String in Haptics.CUES:
		if not Haptics.is_continuous(cue):
			Haptics.play(cue, 2.0)
	for rumble: Array in sent:
		assert_float(rumble[0]).is_less_equal(1.0)
		assert_float(rumble[1]).is_less_equal(1.0)

func test_every_one_shot_cue_is_over_within_a_second() -> void:
	for cue: String in Haptics.CUES:
		if not Haptics.is_continuous(cue):
			assert_float(float(Haptics.CUES[cue].seconds)).override_failure_message(cue).is_less_equal(1.0)

func test_a_held_cue_stops_when_the_calls_stop() -> void:
	Haptics.hold("strain", 0.8)
	assert_bool(Haptics.is_holding("strain")).is_true()
	Haptics._process(Haptics.HOLD_FEED_SECONDS + 0.01)
	assert_bool(Haptics.is_holding("strain")).is_false()

func test_a_held_cue_stops_when_released() -> void:
	Haptics.hold("strain", 0.8)
	Haptics.release("strain")
	assert_bool(Haptics.is_holding("strain")).is_false()

func test_the_engine_hum_is_off_on_low() -> void:
	Haptics.strength = 1
	Haptics.hold("engine", 1.0)
	assert_array(sent).is_empty()

func test_an_unknown_cue_is_ignored() -> void:
	Haptics.play("no_such_rumble")
	assert_array(sent).is_empty()
