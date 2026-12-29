extends GameSuite
# Going out and coming home, as you see it

var place: Node

func before_test() -> void:
	super()
	place = auto_free(Node.new())
	add_child(place)

func after_test() -> void:
	Zone.back_from_sea = Zone.Back.TITLE
	for action: String in ["act", "back"]:
		Input.action_release(action)
	super()

func _until(is_done: Callable, seconds := 15.0) -> bool:
	var give_up := Time.get_ticks_msec() + seconds * 1000.0
	while not is_done.call():
		if Time.get_ticks_msec() > give_up:
			return false
		await get_tree().process_frame
	return true

func _open(path: String) -> Node:
	var opened := (load(path) as PackedScene).instantiate()
	place.add_child(opened)
	return opened

func _here() -> Node:
	return place.get_child(-1)

func test_a_passage_starts_and_ends_where_its_told_to() -> void:
	for comes_in: bool in [true, false]:
		var way := Passage.new(Vector3(-14, 0, 17), -1.2, Vector3(1, 0, 9), -1.6, 4.0, comes_in)
		assert_vector(way.at()).is_equal_approx(Vector3(-14, 0, 17), Vector3.ONE * 0.01)
		assert_float(way.heading()).is_equal_approx(-1.2, 0.01)
		if not comes_in:
			assert_float(way.velocity().length()).is_equal_approx(0.0, 0.01)
		way.skip()
		assert_bool(way.is_over()).is_true()
		assert_vector(way.at()).is_equal_approx(Vector3(1, 0, 9), Vector3.ONE * 0.01)
		assert_float(way.heading()).is_equal_approx(-1.6, 0.01)
		if comes_in:
			assert_float(way.velocity().length()).is_equal_approx(0.0, 0.01)

func _casting_off() -> Home:
	var home := _open(StartScreen.MAIN_SCENE) as Home
	home._start_game(true)
	home.go_hauling()
	await _until(func() -> bool: return home.mode == Zone.Mode.PASSAGE and not home.fx.is_busy())
	return home

func test_casting_off_shows_her_pull_away_with_you_aboard() -> void:
	var home := await _casting_off()
	assert_bool(home.barge.fisher.visible).is_true()
	assert_bool(home.walker.visible).is_false()
	var hand := home.barge.fisher.transform * HarbourFigure.held_at(home.barge.fisher_figure, "l")
	assert_float(hand.distance_to(home.barge.rhoda.tiller_grip().origin)).is_less(0.03)
	await _until(func() -> bool: return home.fx.is_busy())
	assert_float(home.barge.position.distance_to(RooftopPlan.TUG)).is_greater(4.0)
	assert_bool(await _until(func() -> bool: return _here() is NightOut)).is_true()

func test_a_skips_the_way_out() -> void:
	var home := await _casting_off()
	Input.action_press("act")
	for frame in 8:
		await get_tree().process_frame
	assert_bool(home.fx.is_busy()).is_true()

func _coming_home() -> Home:
	GameState.reset()
	GameState.come_home_with([{"name": "Tin trunk", "condition": 1.0, "worth": 20, "fetched": 20}])
	Zone.back_from_sea = Zone.Back.IN_THE_MORNING
	return _open(StartScreen.MAIN_SCENE) as Home

func test_she_comes_alongside_with_what_you_found_and_you_step_off() -> void:
	var home := _coming_home()
	assert_float(home.barge.position.distance_to(RooftopPlan.TUG)).is_greater(8.0)
	assert_int(home.haul_on_deck.get_child_count()).is_equal(1)
	assert_bool(await _until(func() -> bool: return home.mode == Zone.Mode.WALK and home.walker.visible)).is_true()
	assert_vector(home.barge.position).is_equal_approx(RooftopPlan.TUG, Vector3.ONE * 0.05)
	assert_bool(home.barge.fisher.visible).is_false()
	assert_bool(home.barge.can_move).is_false()
	assert_bool(home.camera_rig.hold).is_false()

func test_b_skips_the_way_in() -> void:
	var home := _coming_home()
	await _until(func() -> bool: return not home.fx.is_busy())
	Input.action_press("back")
	assert_bool(await _until(func() -> bool: return home.mode == Zone.Mode.WALK, 0.5)).is_true()
	assert_vector(home.barge.position).is_equal_approx(RooftopPlan.TUG, Vector3.ONE * 0.05)

func test_giving_up_a_night_finds_her_already_moored() -> void:
	GameState.reset()
	GameState.save()
	Zone.back_from_sea = Zone.Back.AT_DUSK
	var home := _open(StartScreen.MAIN_SCENE) as Home
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_vector(home.barge.position).is_equal(RooftopPlan.TUG)

func test_the_night_opens_with_her_under_way_and_yours_to_steer() -> void:
	var out := _open(NightOut.SCENE) as NightOut
	assert_float(out.barge.velocity.length()).is_greater(3.0)
	var ahead := out.rig.camera.global_basis.z.dot(out.barge.forward())
	await _until(func() -> bool: return not out.fx.is_busy())
	assert_float(ahead).is_greater(0.4)
	assert_bool(await _until(func() -> bool: return out._round >= 1.0 and out.rig.camera.global_basis.z.dot(out.barge.forward()) < -0.8, 8.0)).is_true()

func test_you_watch_her_make_for_home_and_can_skip_it() -> void:
	var out := _open(NightOut.SCENE) as NightOut
	await _until(func() -> bool: return not out.fx.is_busy())
	out._tie_up()
	var from := out.barge.position
	for frame in 40:
		await get_tree().process_frame
	assert_bool(out.fx.is_busy()).is_false()
	assert_float(out.barge.position.distance_to(from)).is_greater(0.2)
	Input.action_press("act")
	for frame in 8:
		await get_tree().process_frame
	assert_bool(out.fx.is_busy()).is_true()
