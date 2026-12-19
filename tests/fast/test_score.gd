extends GdUnitTestSuite
# The music's rules: where chords may go, which notes a melody may use, and loops that never click.

func test_every_state_has_a_chord_set_whose_chords_lead_somewhere_else() -> void:
	for state in Score.STATE_NAMES:
		var next: Dictionary = Score.STATES[state].next
		assert_bool(next.has(Score.STATES[state].first)).override_failure_message(state).is_true()
		for chord: String in next:
			assert_bool(Score.CHORDS.has(chord)).override_failure_message("%s: %s is unknown" % [state, chord]).is_true()
			for to: String in next[chord]:
				assert_bool(next.has(to)).override_failure_message("%s: %s -> %s leads nowhere" % [state, chord, to]).is_true()
				assert_str(to).is_not_equal(chord)

func test_a_long_walk_visits_every_chord_of_a_state() -> void:
	for state in Score.STATE_NAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var seen := {}
		var chord: String = Score.STATES[state].first
		for i in 400:
			chord = Score.next_chord(chord, rng, state)
			seen[chord] = true
		assert_int(seen.size()).override_failure_message(state).is_equal(Score.STATES[state].next.size())

func test_day_is_brighter_than_night_and_indoors_comes_through_a_radio() -> void:
	assert_float(Score.STATES.day.cutoff.x).is_greater(Score.STATES.night.cutoff.x)
	assert_float(Score.STATES.indoors.cutoff.y).is_less(Score.STATES.night.cutoff.x + 200.0)
	assert_bool(Score.STATES.indoors.get("crackle", false)).is_true()

func test_the_haul_drops_the_pads_for_a_pulse_that_quickens_with_the_load() -> void:
	assert_bool(Score.STATES.haul.get("pulse", false)).is_true()
	assert_float(Score.STATES.haul.pad_db).is_less_equal(-40.0)
	assert_float(Score.haul_pulse_seconds(1.0)).is_less(Score.haul_pulse_seconds(0.0) * 0.7)
	assert_float(Score.haul_pulse_seconds(0.5)).is_between(Score.haul_pulse_seconds(1.0), Score.haul_pulse_seconds(0.0))

func test_the_state_follows_the_story_the_haul_the_roof_the_storm_and_the_light() -> void:
	assert_str(Score.state_for(false, false, false, 1.0)).is_equal("day")
	assert_str(Score.state_for(false, false, false, 0.0)).is_equal("night")
	assert_str(Score.state_for(false, false, true, 1.0)).is_equal("storm")
	assert_str(Score.state_for(false, true, true, 0.0)).is_equal("indoors")
	assert_str(Score.state_for(true, true, true, 0.0)).is_equal("haul")
	assert_str(Score.state_for(true, false, false, 0.0, "finale")).is_equal("finale")
	assert_str(Score.state_for(false, false, false, 0.0, "ending")).is_equal("ending")

func test_crossfading_between_states_takes_two_to_four_seconds() -> void:
	assert_float(Score.STATE_FADE).is_between(2.0, 4.0)

func test_voices_stay_in_a_warm_range() -> void:
	for chord: String in Score.CHORDS:
		for scale in Score.pad_scales(chord):
			assert_float(scale).is_between(0.4, 1.7)
		assert_float(Score.bass_scale(chord)).is_between(0.7, 1.6)

func test_lead_notes_are_chord_tones_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	for chord: String in Score.CHORDS:
		var tones: Array = Score.CHORDS[chord].pad.map(func(s: int) -> int: return posmod(s, 12))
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
	@warning_ignore("integer_division")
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
	_assert_seamless(Score.render_crackle())

func test_lead_note_fades_to_nothing() -> void:
	var data := Score.render_lead()
	@warning_ignore("integer_division")
	var count := data.size() / 2
	assert_int(count).is_equal(int(Score.LEAD_SECONDS * Score.MIX_RATE))
	assert_int(absi(_sample(data, count - 1))).is_less(800)

func test_the_haul_pulse_starts_and_ends_at_silence() -> void:
	var data := Score.render_pulse()
	@warning_ignore("integer_division")
	var count := data.size() / 2
	assert_int(absi(_sample(data, 0))).is_less(200)
	assert_int(absi(_sample(data, count - 1))).is_less(50)

func test_the_motif_is_six_to_ten_notes_in_the_key_and_the_leads_range() -> void:
	assert_int(Score.MOTIF.size()).is_between(6, 10)
	var in_key := [0, 2, 3, 5, 7, 8, 10]  # D natural minor
	var seconds := 0.0
	for note: Array in Score.MOTIF:
		assert_int(note[0]).is_between(Score.LEAD_RANGE.x, Score.LEAD_RANGE.y)
		assert_array(in_key).contains([posmod(note[0], 12)])
		seconds += note[1]
	assert_float(seconds).is_between(4.0, 10.0)

func test_no_state_scatters_lead_notes_over_the_pads() -> void:
	for state: String in Score.STATE_NAMES:
		assert_bool(Score.STATES[state].lead).override_failure_message("%s plays leads" % state).is_false()
