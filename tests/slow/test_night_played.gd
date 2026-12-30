extends GameSuite
# One night on the pad from the tug to waking at Home, what somebody lost given back, the rest sold to Hex, and dusk

const STEP := 1.0 / 60.0  # Seconds a frame, however fast the machine is
const EVERY_HAUL: Array[String] = ["lower_swing", "lower_ratchet", "lower_cable", "lower_plip", "lower_bed", "hook_bite", "silt_free", "winch_click_old", "surface_rise", "gap_lined_up", "still_ready"]
const GIVE_UP := 1200.0  # Seconds of play

func after_test() -> void:
	Engine.time_scale = 1.0
	Zone.back_from_sea = Zone.Back.TITLE
	super()

@warning_ignore("unused_parameter")  # gdUnit reads it
func test_a_full_night_from_dusk_to_waking_up(timeout := 3600000) -> void:
	var place: Node = auto_free(Node.new())
	add_child(place)
	var first: Home = (load(Home.SCENE) as PackedScene).instantiate()
	place.add_child(first)
	first._start_game(true)
	var day := GameState.day
	var credits := GameState.credits
	first.open_menu(first.cabin_menu())
	first.current_menu.choose("haul")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pad := HaulPad.new(SteerPlayer.Skill.AVERAGE, rng)
	var played := 0.0
	var frames_sailed := 0
	var frames_heard := 0
	var heard := {}  # Cue -> how many times
	var held := {}
	var pieces: Array[String] = []  # Music, in the order it came
	var at_sea := false
	while played < GIVE_UP:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		played += delta
		Engine.time_scale = clampf(Engine.time_scale * STEP / maxf(delta, 0.0001), 0.5, 40.0)
		var here := place.get_child(place.get_child_count() - 1)
		if here is NightOut and not (here as NightOut).fx.is_busy():
			var out := here as NightOut
			pad.play(out, delta)
			frames_sailed += 1
			frames_heard += int(Audio.engine_player.playing and Audio.water_player.playing)
			if not at_sea:
				at_sea = true
				Audio.cue_history.clear()
			for cue: String in Audio.cue_history:
				heard[cue] = heard.get(cue, 0) + 1
			Audio.cue_history.clear()
			for cue: String in Audio.held_cues():
				held[cue] = true
			if pieces.is_empty() or pieces[-1] != out.music.piece:
				pieces.append(out.music.piece)
		elif here is Home and here != first:
			break
	pad.let_go()
	var home := place.get_child(place.get_child_count() - 1) as Home
	assert_object(home).is_not_null()
	var made := GameState.haul_value()
	var lost := Treasures.aboard(GameState.treasures)
	assert_array(lost).is_not_empty()
	assert_int(GameState.haul.size() + lost.size()).is_equal(HaulNight.HOLD)
	assert_int(made).is_greater(GameState.haul.size() * 10)
	assert_int(GameState.credits).is_equal(credits)
	assert_int(GameState.day).is_equal(day + 1)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)
	assert_int(home.mode).is_not_equal(Zone.Mode.TITLE)
	assert_int(frames_sailed).is_greater(0)
	assert_int(frames_heard).is_equal(frames_sailed)
	_assert_every_haul_was_heard(heard, held)
	assert_str(pieces[0]).is_equal("heading_out")
	assert_int(pieces.count("heading_out")).is_equal(1)
	assert_int(pieces.count("held")).is_equal(HaulNight.HOLD)
	assert_array(pieces).contains(["homeward"])
	await _assert_nothing_is_stuck_on(home)
	for it: Dictionary in lost:
		if it.kind == Treasures.SIGN:
			home.hand_hex_the_sign(it.id)
		else:
			home.walking.talk_on_foot(it.owner)
			home._resume_free()
		assert_bool(Treasures.is_home(GameState.treasures, it.id)).is_true()
	assert_int(GameState.credits).is_equal(credits)
	home.open_menu(home.local_menu("hex"))
	home.current_menu.choose("sell_haul")
	assert_int(GameState.credits).is_equal(credits + made)
	assert_array(GameState.haul).is_empty()
	home.current_menu.choose("leave")
	for frame in 1200:
		await get_tree().process_frame
		if frame > 10 and home.mode == Zone.Mode.WALK and not home.fx.is_busy():
			break
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

func _assert_every_haul_was_heard(heard: Dictionary, held: Dictionary) -> void:
	for cue in EVERY_HAUL:
		assert_int(heard.get(cue, 0)).override_failure_message("%s in %s" % [cue, heard]).is_greater_equal(HaulNight.HOLD)
	for start: String in ["surface_", "found_", "stow_"]:
		var times := 0
		for cue: String in heard:
			if cue.begins_with(start) and cue != "surface_rise":
				times += heard[cue]
		assert_int(times).override_failure_message("%s in %s" % [start, heard]).is_equal(HaulNight.HOLD)
	assert_array(held.keys()).contains(["winch_growl_old", "cable_strain", "silt_strain", "surface_drips", "still_hum"])
	assert_array(heard.keys()).contains(["gap_tick_left", "gap_tick_right", "buoy_bell"])
	assert_int(heard["still_ready"]).is_less_equal(HaulNight.HOLD + 2)

func _assert_nothing_is_stuck_on(home: Home) -> void:
	Engine.time_scale = 1.0
	assert_bool(Audio.engine_player.playing).is_true()
	while home.mode == Zone.Mode.PASSAGE or home.fx.is_busy():
		await get_tree().process_frame
	for frame in 180:
		await get_tree().process_frame
	assert_array(Music._sounding.keys().filter(func(piece: String) -> bool: return piece != "homeward_end")).is_empty()
	assert_array(Audio.held_cues()).is_empty()
	assert_float(Audio.hushed).is_equal(0.0)
	for player: AudioStreamPlayer in [Audio.engine_player, Audio.water_player] + Audio.cue_players:
		assert_bool(player.playing or player.stream_paused).override_failure_message(str(Audio._cue_on.get(player))).is_false()
