extends GameSuite
# A night's hauling joined to the ward: out from the cabin at dusk, back paid in the morning or empty-handed at dusk

var place: Node

func before_test() -> void:
	super()
	place = auto_free(Node.new())
	add_child(place)

func after_test() -> void:
	Ward.back_from_sea = Ward.Back.TITLE
	for action: String in ["act", "back", "throttle"]:
		Input.action_release(action)
	super()

func _ward() -> Ward:
	var ward: Ward = (load(StartScreen.MAIN_SCENE) as PackedScene).instantiate()
	place.add_child(ward)
	return ward

func _night_out() -> NightOut:
	GameState.save()
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	place.add_child(out)
	return out

func _until(is_done: Callable, seconds := 15.0) -> bool:
	var give_up := Time.get_ticks_msec() + seconds * 1000.0
	while not is_done.call():
		if Time.get_ticks_msec() > give_up:
			return false
		await get_tree().process_frame
	return true

func _only_child() -> Node:
	return place.get_child(place.get_child_count() - 1)

func test_the_cabin_offers_hauling_only_at_dusk() -> void:
	var ward := _ward()
	ward._start_game(true)
	ward.open_menu(CabinMenu.new(ward))
	assert_array(ward.menu.options.map(func(o: Dictionary) -> String: return o.id)).contains(["haul"])
	GameState.hour = 10.0
	ward.open_menu(CabinMenu.new(ward))
	assert_array(ward.menu.options.map(func(o: Dictionary) -> String: return o.id)).not_contains(["haul"])

func test_the_cabin_row_puts_to_sea() -> void:
	var ward := _ward()
	ward._start_game(true)
	ward.open_menu(CabinMenu.new(ward))
	ward.current_menu.choose("haul")
	assert_bool(await _until(func() -> bool: return _only_child() is NightOut)).is_true()
	assert_int(place.get_child_count()).is_equal(1)

func test_tying_up_pays_and_wakes_in_the_ward_next_morning() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var day := GameState.day
	var credits := GameState.credits
	out.night.results.append({"name": "Trunk", "condition": 1.0, "worth": 20, "fetched": 20})
	out._tie_up()
	assert_int(GameState.credits).is_equal(credits + 20)
	assert_int(GameState.day).is_equal(day + 1)
	out._go_home(true)
	assert_bool(await _until(func() -> bool: return _only_child() is Ward)).is_true()
	var ward := _only_child() as Ward
	assert_int(ward.mode).is_not_equal(Ward.Mode.TITLE)
	assert_int(GameState.credits).is_equal(credits + 20)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)

func test_giving_up_goes_back_to_the_same_dusk_unpaid() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var day := GameState.day
	var credits := GameState.credits
	out.night.results.append({"name": "Trunk", "condition": 1.0, "worth": 20, "fetched": 20})
	out._open_the_menu()
	out._on_chosen("give_up")
	assert_bool(await _until(func() -> bool: return _only_child() is Ward)).is_true()
	assert_int((_only_child() as Ward).mode).is_equal(Ward.Mode.ROAM)
	assert_int(GameState.day).is_equal(day)
	assert_int(GameState.credits).is_equal(credits)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)

func test_only_clear_days_leave_the_sea_calm() -> void:
	assert_float(NightOut.swell_in("clear")).is_equal(0.0)
	for weather: String in ["downpour", "sunset", "storm"]:
		assert_float(NightOut.swell_in(weather)).is_equal(NightSea.LIGHT)

func test_the_tug_rises_with_the_swell() -> void:
	var out := _night_out()
	out.sea.swell = NightSea.LIGHT
	out.barge.position = Vector3(-250, 0, 90)
	var highest := 0.0
	for frame in 240:
		out.sea.time += 0.05
		out.barge._process(0.05)
		highest = maxf(highest, out.barge.heave)
	assert_float(highest).is_between(0.05, 1.0)
