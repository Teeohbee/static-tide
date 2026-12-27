extends GameSuite
# Signs for Hex to mend, and dusk falling when you leave the counter

const STEP := 1.0 / 60.0

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	GameState.hour = 10.0

func _bring_signs(ids: Array) -> void:
	for id: String in ids:
		GameState.treasures[id] = Treasures.ABOARD
	GameState.changed.emit()

func _hand_over(id: String) -> void:
	home.open_menu(home.local_menu("hex"))
	home.current_menu.choose("mend:" + id)
	home.dialogue.finished.emit()

func _leave_the_counter() -> void:
	home.current_menu.choose("leave")
	for i in 600:
		await get_tree().process_frame
		if i > 10 and not home.fx.is_busy():
			return

func _watch() -> HomeSignsMode:
	return home.mode_controllers[Zone.Mode.SIGNS]

func test_every_sign_has_a_place_and_a_shape() -> void:
	assert_array(Treasures.ids(Treasures.SIGN)).contains_exactly_in_any_order(RooftopPlan.SIGNS.keys())
	assert_int(RooftopPlan.SIGNS.size()).is_equal(6)
	for id: String in RooftopPlan.SIGNS:
		assert_array(Treasures.record(id).tubes).is_not_empty()
		assert_bool(HomeTalk.data().mends.has(id)).is_true()

func test_hex_takes_a_sign_for_nothing_and_says_something() -> void:
	_bring_signs(["neon_cat"])
	home.open_menu(home.local_menu("hex"))
	assert_str(home.menu.options[0].value).is_equal("FREE")
	home.current_menu.choose("mend:neon_cat")
	assert_str(home.dialogue.lines[0].text).is_equal(HomeTalk.data().mends.neon_cat[0])
	assert_int(GameState.credits).is_equal(0)
	assert_array(home.signs.shown()).is_empty()
	GameState.load_from_disk()
	assert_bool(Treasures.is_home(GameState.treasures, "neon_cat")).is_true()

func test_a_sign_lights_as_dusk_falls_on_leaving_the_counter() -> void:
	_bring_signs(["neon_cat"])
	_hand_over("neon_cat")
	await _leave_the_counter()
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_int(home.mode).is_equal(Zone.Mode.SIGNS)
	assert_vector(home.camera.global_position).is_equal_approx(Home.sign_view("neon_cat").origin, Vector3.ONE * 0.01)

func test_two_signs_light_one_after_the_other() -> void:
	_bring_signs(["neon_moon", "neon_cat"])
	_hand_over("neon_moon")
	_hand_over("neon_cat")
	await _leave_the_counter()
	assert_array(_watch().due).is_equal(["neon_moon", "neon_cat"])
	var lit: Array[String] = []
	for i in 1200:
		await get_tree().process_frame
		for id: String in ["neon_moon", "neon_cat"]:
			if home.signs.is_lit(id) and id not in lit:
				lit.append(id)
				assert_int(home.signs.shown().size()).is_equal(2)
		if home.mode == Zone.Mode.WALK:
			break
	assert_array(lit).is_equal(["neon_moon", "neon_cat"])
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_int(Audio.cue_history.count("sign_lights")).is_equal(2)

func test_selling_brings_dusk_with_no_sign_to_watch() -> void:
	GameState.haul = [{"name": SalvageThing.records()[0].name, "worth": 20, "fetched": 20, "condition": 1.0}]
	home.open_menu(home.local_menu("hex"))
	home.current_menu.choose("sell_haul")
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)
	await _leave_the_counter()
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

func test_leaving_with_nothing_done_leaves_the_day_alone() -> void:
	home.open_menu(home.local_menu("hex"))
	home.current_menu.choose("leave")
	assert_float(GameState.hour).is_equal(10.0)
	assert_bool(home.fx.is_busy()).is_false()

func test_the_stutter_ends_lit() -> void:
	assert_bool(HomeSignsMode.is_on(-0.01)).is_false()
	assert_bool(HomeSignsMode.is_on(HomeSignsMode.OFF[0].x + 0.01)).is_false()
	assert_bool(HomeSignsMode.is_on(HomeSignsMode.STUTTERS)).is_true()

func test_mended_signs_are_up_and_lit_when_you_come_back() -> void:
	_bring_signs(["neon_moon"])
	GameState.hand_over("neon_moon")
	GameState.save()
	home._start_game(false)
	assert_array(home.signs.shown()).is_equal(["neon_moon"])
	assert_bool(home.signs.is_lit("neon_moon")).is_true()
	assert_str(home.progress()[1]).is_equal("SIGNS LIT 1 OF 6")
