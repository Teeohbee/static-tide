extends GdUnitTestSuite
# SoundKit makes every sound effect in code: chimes, footsteps and rain. These check
# the shape of what it renders (length, loop points, no click at the loop seam), not how it sounds.

var _held: AudioStreamWAV
var _held_bytes: PackedByteArray

# AudioStreamWAV.data copies the whole sound on every read
func _bytes(wav: AudioStreamWAV) -> PackedByteArray:
	if wav != _held:
		_held = wav
		_held_bytes = wav.data
	return _held_bytes

func _sample(wav: AudioStreamWAV, index: int) -> int:
	return _bytes(wav).decode_s16(index * 2)

func _frame_count(wav: AudioStreamWAV) -> int:
	@warning_ignore("integer_division")
	return _bytes(wav).size() / 2

func _loudest_sample(wav: AudioStreamWAV) -> int:
	var loudest := 0
	for index in _frame_count(wav):
		loudest = maxi(loudest, absi(_sample(wav, index)))
	return loudest

# Played by the mixer, going round is the same as its start following straight on from its end
func _assert_loops_without_a_click(wav: AudioStreamWAV) -> void:
	assert_int(wav.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	assert_int(wav.loop_begin).is_equal(0)
	var straight_on := wav.duplicate() as AudioStreamWAV
	var width := 4 if wav.stereo else 2
	var once := _bytes(wav).slice(0, wav.loop_end * width)
	straight_on.loop_mode = AudioStreamWAV.LOOP_DISABLED
	straight_on.data = once + once
	var heard: Array[PackedVector2Array] = []
	for stream: AudioStreamWAV in [wav, straight_on]:
		var playback := stream.instantiate_playback()
		playback.start(float(wav.loop_end) / wav.mix_rate - 0.05)
		heard.append(playback.mix_audio(1.0, 4096))
	var off := 0.0
	for i in heard[0].size():
		off = maxf(off, heard[0][i].distance_to(heard[1][i]))
	assert_float(off).is_less(0.001)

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

func test_a_dry_footstep_is_the_same_step_without_the_splash() -> void:
	var wet := SoundKit.footstep(3)
	var dry := SoundKit.footstep(3, false)
	assert_int(_frame_count(dry)).is_equal(_frame_count(wet))
	assert_bool(dry.data == wet.data).is_false()
	assert_int(_loudest_sample(dry)).is_greater(0)

func test_a_footstep_fades_out_to_silence() -> void:
	var step := SoundKit.footstep(3)
	assert_int(absi(_sample(step, _frame_count(step) - 1))).is_less(50)

const LOUDEST_CLEAN := 32111  # 0.98 of full scale: anything louder is clipping

func _assert_clean_one_shot(wav: AudioStreamWAV, label: String) -> void:
	assert_int(wav.loop_mode).override_failure_message(label).is_equal(AudioStreamWAV.LOOP_DISABLED)
	assert_int(_loudest_sample(wav)).override_failure_message(label + " is silent").is_greater(3000)
	assert_int(_loudest_sample(wav)).override_failure_message(label + " clips").is_less(LOUDEST_CLEAN)
	assert_int(absi(_sample(wav, _frame_count(wav) - 1))).override_failure_message(label + " ends in a click").is_less(200)

func test_the_palette_generators_are_heard_do_not_clip_and_end_in_silence() -> void:
	_assert_clean_one_shot(SoundKit.noise_burst(1800.0, 0.03, 0.2), "noise burst")
	_assert_clean_one_shot(SoundKit.thump(70.0, 0.3), "thump")
	_assert_clean_one_shot(SoundKit.metal(1200.0, 0.0), "harmonic metal")
	_assert_clean_one_shot(SoundKit.metal(1200.0, 1.0), "inharmonic metal")
	_assert_clean_one_shot(SoundKit.coin(), "coin")
	_assert_clean_one_shot(SoundKit.register(), "register")
	_assert_clean_one_shot(SoundKit.gift(), "gift")
	_assert_clean_one_shot(SoundKit.door(), "door")
	_assert_clean_one_shot(SoundKit.hull_bump(), "hull bump")

func test_a_noise_burst_swells_for_its_attack() -> void:
	var slow := SoundKit.noise_burst(1800.0, 0.1, 0.2)
	var first_ms := int(0.005 * SoundKit.MIX_RATE)
	var loudest_early := 0
	for index in first_ms:
		loudest_early = maxi(loudest_early, absi(_sample(slow, index)))
	@warning_ignore("integer_division")
	assert_int(loudest_early).is_less(_loudest_sample(slow) / 4)

func test_the_register_ends_on_the_coin_after_the_drawer() -> void:
	assert_int(_frame_count(SoundKit.register())).is_greater(_frame_count(SoundKit.coin()))

func _channel(wav: AudioStreamWAV, frame: int, right: bool) -> int:
	return _bytes(wav).decode_s16(frame * 4 + (2 if right else 0))

func test_each_rain_loop_is_wide_full_rate_and_loops_without_a_click() -> void:
	for kind: String in SoundKit.RAIN_KINDS:
		var wav := SoundKit.rain_loop(kind)
		assert_bool(wav.stereo).override_failure_message(kind).is_true()
		assert_int(wav.mix_rate).is_equal(44100)
		var frames := wav.loop_end
		var left_and_right := 0.0
		var left_only := 0.0
		for frame in frames:
			var l := _channel(wav, frame, false)
			left_and_right += l * _channel(wav, frame, true)
			left_only += l * l
		assert_float(absf(left_and_right) / left_only).override_failure_message(kind + " is mono").is_less(0.5)
		_assert_loops_without_a_click(wav)

func test_the_canal_goes_quiet_between_drops() -> void:
	var wav := SoundKit.rain_loop("water")
	var window := int(0.01 * wav.mix_rate)
	var peaks: Array[int] = []
	for start in range(0, wav.loop_end - window, window):
		var peak := 0
		for frame in range(start, start + window):
			peak = maxi(peak, absi(_channel(wav, frame, false)))
		peaks.append(peak)
	peaks.sort()
	@warning_ignore("integer_division")
	var typical := peaks[peaks.size() / 2]
	assert_float(float(typical) / peaks[-1]).is_less(0.15)

func test_the_city_hum_sits_high_enough_for_small_speakers() -> void:
	var hum := SoundKit.hum_loop()
	var crossings := 0
	for index in range(1, int(SoundKit.MIX_RATE)):
		if (_sample(hum, index - 1) < 0) != (_sample(hum, index) < 0):
			crossings += 1
	assert_int(crossings).is_greater_equal(2 * 100)  # Nothing below 100 Hz
	_assert_loops_without_a_click(hum)

func test_thunder_cracks_then_rolls_on_for_seconds() -> void:
	var thunder := SoundKit.thunder()
	_assert_clean_one_shot(thunder, "thunder")
	assert_float(_frame_count(thunder) / SoundKit.MIX_RATE).is_between(3.0, 6.0)
	var crack := 0
	for index in int(0.1 * SoundKit.MIX_RATE):
		crack = maxi(crack, absi(_sample(thunder, index)))
	@warning_ignore("integer_division")
	assert_int(crack).is_greater(_loudest_sample(thunder) / 3)

func test_the_neon_buzz_is_heard_and_ends_in_silence() -> void:
	_assert_clean_one_shot(SoundKit.buzz_up(), "buzz up")
	_assert_clean_one_shot(SoundKit.sign_lights(), "sign lights")

func test_every_place_loop_loops_without_a_click() -> void:
	for kind: String in SoundEmitters.SPECS:
		var wav := SoundKit.place_loop(kind)
		_assert_loops_without_a_click(wav)
		assert_float(_frame_count(wav) / SoundKit.MIX_RATE).override_failure_message(kind).is_between(2.0, 6.0)
