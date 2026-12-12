extends GdUnitTestSuite
# The music's rules: where chords may go, which notes a melody may use, and loops that never click.

func test_every_chord_leads_somewhere_else_that_exists() -> void:
	for chord in Score.CHORDS:
		assert_bool(Score.NEXT.has(chord)).override_failure_message("%s has nowhere to go" % chord).is_true()
		for next in Score.NEXT[chord]:
			assert_bool(Score.CHORDS.has(next)).override_failure_message("%s -> %s is unknown" % [chord, next]).is_true()
			assert_str(next).is_not_equal(chord)

func test_a_long_walk_visits_every_chord() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := {}
	var chord := Score.FIRST_CHORD
	for i in 400:
		chord = Score.next_chord(chord, rng)
		seen[chord] = true
	assert_int(seen.size()).is_equal(Score.CHORDS.size())

func test_voices_stay_in_a_warm_range() -> void:
	for chord in Score.CHORDS:
		for scale in Score.pad_scales(chord):
			assert_float(scale).is_between(0.4, 1.7)
		assert_float(Score.bass_scale(chord)).is_between(0.7, 1.6)

func test_lead_notes_are_chord_tones_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	for chord in Score.CHORDS:
		var tones: Array = Score.CHORDS[chord].pad.map(func(s): return posmod(s, 12))
		tones.append(posmod(Score.CHORDS[chord].bass, 12))
		var notes := Score.lead_notes(chord)
		assert_int(notes.size()).is_greater_equal(3)
		for n in notes:
			assert_int(n).is_between(Score.LEAD_RANGE.x, Score.LEAD_RANGE.y)
			assert_array(tones).contains([posmod(n, 12)])
		for i in 20:
			rng.seed = i
			var phrase := Score.lead_phrase(chord, rng)
			assert_int(phrase.size()).is_between(1, 3)
			for n in phrase:
				assert_array(notes).contains([n])

func _sample(data: PackedByteArray, i: int) -> int:
	return data.decode_s16(i * 2)

# The jump from the last sample back to the first must be no bigger than an ordinary step inside the loop
func _assert_seamless(data: PackedByteArray) -> void:
	var count := data.size() / 2
	assert_int(count).is_equal(int(Score.PAD_LOOP * Score.MIX_RATE))
	var biggest := 0
	for i in range(1, count):
		biggest = maxi(biggest, absi(_sample(data, i) - _sample(data, i - 1)))
	var wrap := absi(_sample(data, 0) - _sample(data, count - 1))
	assert_int(wrap).is_less_equal(biggest)
	assert_int(biggest).is_greater(0)

func test_pad_and_bass_loop_without_a_click() -> void:
	_assert_seamless(Score.render_pad())
	_assert_seamless(Score.render_bass())

func test_lead_note_fades_to_nothing() -> void:
	var data := Score.render_lead()
	var count := data.size() / 2
	assert_int(count).is_equal(int(Score.LEAD_SECONDS * Score.MIX_RATE))
	assert_int(absi(_sample(data, count - 1))).is_less(800)
