extends GdUnitTestSuite
# SoundKit makes every sound effect in code: chimes, footsteps and the engine, water and winch loops. These check
# the shape of what it renders (length, loop points, no click at the loop seam), not how it sounds.

func _sample(wav: AudioStreamWAV, index: int) -> int:
	return wav.data.decode_s16(index * 2)

func _frame_count(wav: AudioStreamWAV) -> int:
	return wav.data.size() / 2

func _loudest_sample(wav: AudioStreamWAV) -> int:
	var loudest := 0
	for index in _frame_count(wav):
		loudest = maxi(loudest, absi(_sample(wav, index)))
	return loudest

# The jump from the last sample back to the first must be no bigger than an ordinary step inside the loop
func _assert_loops_without_a_click(wav: AudioStreamWAV) -> void:
	assert_int(wav.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(wav.loop_begin).is_equal(0)
	assert_int(wav.loop_end).is_equal(_frame_count(wav))
	var biggest_step := 0
	for index in range(1, _frame_count(wav)):
		biggest_step = maxi(biggest_step, absi(_sample(wav, index) - _sample(wav, index - 1)))
	var wrap_step := absi(_sample(wav, 0) - _sample(wav, _frame_count(wav) - 1))
	assert_int(wrap_step).is_less_equal(biggest_step)
	assert_int(biggest_step).is_greater(0)

func test_a_chime_lasts_its_notes_plus_a_tail_and_does_not_loop() -> void:
	var wav := SoundKit.chime([880.0, 1320.0], 0.08, 0.4)
	var expected_frames := int(0.08 * SoundKit.MIX_RATE) * 2 + int(SoundKit.CHIME_TAIL_SECONDS * SoundKit.MIX_RATE)
	assert_int(_frame_count(wav)).is_equal(expected_frames)
	assert_int(wav.loop_mode).is_equal(AudioStreamWAV.LOOP_DISABLED)
	assert_int(wav.mix_rate).is_equal(int(SoundKit.MIX_RATE))
	assert_int(_loudest_sample(wav)).is_greater(0)

func test_footsteps_are_short_and_each_variation_differs() -> void:
	var first_step := SoundKit.footstep(1)
	var second_step := SoundKit.footstep(2)
	assert_float(_frame_count(first_step) / SoundKit.MIX_RATE).is_less(0.3)
	assert_int(_loudest_sample(first_step)).is_greater(0)
	assert_bool(first_step.data == second_step.data).is_false()
	assert_int(first_step.loop_mode).is_equal(AudioStreamWAV.LOOP_DISABLED)

func test_a_footstep_fades_out_to_silence() -> void:
	var step := SoundKit.footstep(3)
	assert_int(absi(_sample(step, _frame_count(step) - 1))).is_less(50)

func test_the_engine_loop_never_clicks() -> void:
	_assert_loops_without_a_click(SoundKit.engine_loop())

func test_the_water_lap_loop_never_clicks() -> void:
	_assert_loops_without_a_click(SoundKit.water_lap_loop())

func test_the_winch_loop_never_clicks() -> void:
	_assert_loops_without_a_click(SoundKit.winch_loop())
