extends GameSuite
# The score changes with where you are: a state change melts one chord set into the next

func _wait_for_the_score() -> void:
	for i in 600:
		if Ambience.chord != "":
			return
		await get_tree().process_frame

func _sounding_sets() -> int:
	var sounding := 0
	for players: Array in Ambience._voice_sets:
		if players.any(func(p: AudioStreamPlayer) -> bool: return p.playing):
			sounding += 1
	return sounding

func after_test() -> void:
	super()
	Ambience.set_music_state("night")
	Ambience.haul_load = 0.0
	Ambience._motif_left = 0.0
	Ambience._motif_pending = false
	Ambience._lead_queue.clear()

func test_a_state_change_crossfades_rather_than_cutting() -> void:
	await _wait_for_the_score()
	Ambience.set_music_state("night")
	await get_tree().create_timer(Score.STATE_FADE + 0.5).timeout
	Ambience.set_music_state("day")
	assert_str(Ambience.music_state).is_equal("day")
	assert_dict(Score.STATES.day.next).contains_keys([Ambience.chord])
	assert_int(_sounding_sets()).is_equal(2)
	await get_tree().create_timer(Score.STATE_FADE + 0.5).timeout
	assert_int(_sounding_sets()).is_equal(1)

func test_a_quick_change_there_and_back_leaves_no_chord_cut_short() -> void:
	await _wait_for_the_score()
	Ambience.set_music_state("night")
	await get_tree().create_timer(Score.STATE_FADE + 0.5).timeout
	Ambience.set_music_state("indoors")
	await get_tree().create_timer(0.5).timeout
	Ambience.set_music_state("night")
	assert_int(_sounding_sets()).is_equal(3)

func test_the_motif_waits_for_the_score_and_plays_its_notes_in_order() -> void:
	await _wait_for_the_score()
	var previous_count := Ambience.motifs_played
	Ambience.play_motif()
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)
	assert_array(Ambience._lead_queue.map(func(q: Array) -> int: return q[1])).is_equal(Score.MOTIF.map(func(n: Array) -> int: return n[0]))

func test_the_ending_plays_the_motif() -> void:
	await _wait_for_the_score()
	var previous_count := Ambience.motifs_played
	Ambience.set_music_state("ending")
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)

func test_rui_first_mentioning_mei_plays_the_motif_once() -> void:
	await _wait_for_the_score()
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	var previous_count := Ambience.motifs_played
	home.play_dialogue([{"who": "Auntie Rui", "text": "The weather's turning."}], Callable())
	assert_int(Ambience.motifs_played).is_equal(previous_count)
	home.play_dialogue([{"who": "Auntie Rui", "text": "Mei used to bring me these."}], Callable())
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)
	await get_tree().create_timer(7.0).timeout
	home.play_dialogue([{"who": "Auntie Rui", "text": "Mei's roe jar."}], Callable())
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)

func test_the_title_plays_the_motif_once_the_ending_is_seen() -> void:
	await _wait_for_the_score()
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	var previous_count := Ambience.motifs_played
	home._open_title()
	assert_int(Ambience.motifs_played).is_equal(previous_count)
	GameState.set_flag("ending_seen")
	home._open_title()
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)
	home.title_back()
	assert_int(Ambience.motifs_played).is_equal(previous_count + 1)

func test_a_change_of_state_lets_the_motif_finish() -> void:
	await _wait_for_the_score()
	Ambience.play_motif()
	await get_tree().create_timer(1.0).timeout
	var left: int = Ambience._lead_queue.size()
	Ambience.set_music_state("day")
	assert_int(Ambience._lead_queue.size()).is_equal(left)
	assert_bool(Ambience.motif_playing()).is_true()

func test_the_haul_pulses_faster_under_load() -> void:
	await _wait_for_the_score()
	Ambience.set_music_state("haul")
	Ambience.haul_load = 0.0
	assert_float(Ambience.pulse_seconds()).is_equal_approx(Score.haul_pulse_seconds(0.0), 0.001)
	Ambience.haul_load = 1.0
	assert_float(Ambience.pulse_seconds()).is_equal_approx(Score.haul_pulse_seconds(1.0), 0.001)

func test_indoors_the_radio_crackles_and_outdoors_it_doesnt() -> void:
	await _wait_for_the_score()
	Ambience.set_music_state("indoors")
	assert_bool(Ambience.crackle_player.playing).is_true()
	Ambience.set_music_state("night")
	await get_tree().create_timer(Score.STATE_FADE + 0.5).timeout
	assert_bool(Ambience.crackle_player.playing).is_false()

func test_home_picks_the_state_from_the_clock() -> void:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	for i in 5:
		await get_tree().process_frame
	assert_str(Ambience.music_state).is_equal(Score.state_for(false, Ambience.indoors, Ambience.storming, home._daylight))
