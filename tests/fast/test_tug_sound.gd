extends GdUnitTestSuite

const STEPS := 100
const LAYER_LUFS: Array[float] = [-31.0, -29.0, -27.5, -26.0]  # As tools/audio/tug.py makes them

# The layers as they add up, for a cue whose neighbouring layers are this much alike
func _loudness(cue: String, revs: float) -> float:
	var layers := TugSound.engine_layers(cue, revs)
	var power := 0.0
	for i in layers.size():
		var level := db_to_linear(layers[i] + LAYER_LUFS[i])
		power += level * level
		if i > 0:
			power += 2.0 * TugSound.ENGINES[cue].alike * level * db_to_linear(layers[i - 1] + LAYER_LUFS[i - 1])
	return linear_to_db(sqrt(power))

func test_each_engine_you_buy_has_its_own_sound() -> void:
	var heard := {}
	for level in Upgrades.max_level("engine") + 1:
		var cue := TugSound.engine_at(level)
		assert_bool(Audio.CUES.has(cue)).override_failure_message(cue).is_true()
		heard[cue] = true
	assert_int(heard.size()).is_equal(Upgrades.max_level("engine") + 1)

func test_every_engine_gets_quicker_and_never_dips_as_it_works_harder() -> void:
	for cue: String in TugSound.ENGINES:
		for step in STEPS:
			var easier := step / float(STEPS)
			var harder := (step + 1) / float(STEPS)
			assert_float(TugSound.pitch(cue, harder)).override_failure_message("%s at %.2f" % [cue, harder]).is_greater(TugSound.pitch(cue, easier))
			assert_float(_loudness(cue, harder)).override_failure_message("%s at %.2f" % [cue, harder]).is_greater(_loudness(cue, easier))
		assert_float(_loudness(cue, 1.0) - _loudness(cue, 0.0)).is_equal_approx(5.0, 0.1)

func test_flat_out_and_ticking_over_are_one_layer_each_as_it_was_made() -> void:
	for cue: String in TugSound.ENGINES:
		assert_array(TugSound.engine_layers(cue, 0.0)).is_equal([0.0, Audio.SILENT_DB, Audio.SILENT_DB, Audio.SILENT_DB])
		assert_array(TugSound.engine_layers(cue, 1.0)).is_equal([Audio.SILENT_DB, Audio.SILENT_DB, Audio.SILENT_DB, 0.0])

func test_the_engine_works_as_hard_as_she_is_fast() -> void:
	assert_float(TugSound.work(0.8, 1.0)).is_greater(TugSound.work(0.4, 1.0))
	assert_float(TugSound.work(1.0, 1.0)).is_equal(1.0)

func test_at_a_standstill_it_ticks_over_whatever_the_throttle() -> void:
	for throttle: float in [-1.0, 0.0, 1.0]:
		assert_float(TugSound.work(0.0, throttle)).is_equal(0.0)

func test_astern_counts_as_speed() -> void:
	assert_float(TugSound.work(-0.4, -1.0)).is_equal(TugSound.work(0.4, 1.0))
	assert_array(TugSound.water_layers(-0.4)).is_equal(TugSound.water_layers(0.4))

func test_letting_go_drops_the_revs_while_she_still_carries_way() -> void:
	assert_float(TugSound.work(0.8, 0.0)).is_less(TugSound.work(0.8, 1.0) * 0.5)
	assert_float(TugSound.work(0.8, 0.0)).is_greater(TugSound.work(0.4, 0.0))

func test_the_wash_rises_with_speed_and_the_laps_give_way_to_it() -> void:
	var still := TugSound.water_layers(0.0)
	var fast := TugSound.water_layers(1.0)
	assert_array(still).is_equal([Audio.SILENT_DB, 0.0])
	assert_float(fast[0]).is_equal(0.0)
	assert_float(fast[1]).is_less(-10.0)
	assert_float(TugSound.water_layers(0.6)[0]).is_between(TugSound.water_layers(0.3)[0], fast[0])

func test_the_water_never_jumps_however_suddenly_she_starts_or_stops() -> void:
	for change: Array in [[0.0, 1.0], [0.3, 1.0], [1.0, 0.0]]:
		var sound := TugSound.new()
		for frame in 600:
			sound.step(change[0], 1.0, 1.0 / 60.0)
		var was := TugSound.water_layers(sound.way)
		for frame in 300:
			sound.step(change[1], 1.0, 1.0 / 60.0)
			var now := TugSound.water_layers(sound.way)
			for layer in now.size():
				var jump := absf(db_to_linear(now[layer]) - db_to_linear(was[layer]))
				assert_float(jump).override_failure_message("%s: layer %d by %.2f at frame %d" % [change, layer, jump, frame]).is_less(0.1)
			was = now
		assert_float(sound.way).is_equal_approx(change[1], 0.02)

func test_the_revs_take_a_moment_at_any_frame_rate() -> void:
	for frame_rate: int in [30, 60, 240]:
		var sound := TugSound.new()
		for frame in int(0.2 * frame_rate):
			sound.step(1.0, 1.0, 1.0 / frame_rate)
		assert_float(sound.revs).override_failure_message("%d fps" % frame_rate).is_between(0.2, 0.8)
		for frame in 3 * frame_rate:
			sound.step(1.0, 1.0, 1.0 / frame_rate)
		assert_float(sound.revs).override_failure_message("%d fps" % frame_rate).is_greater(0.99)
