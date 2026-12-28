extends GameSuite
# A night's hauling joined to Home: out on the tug, back with finds in the morning or empty-handed at dusk

var place: Node

func before_test() -> void:
	super()
	place = auto_free(Node.new())
	add_child(place)

func after_test() -> void:
	Zone.back_from_sea = Zone.Back.TITLE
	for action: String in ["act", "back", "throttle"]:
		Input.action_release(action)
	super()

func _home() -> Home:
	var home: Home = (load(StartScreen.MAIN_SCENE) as PackedScene).instantiate()
	place.add_child(home)
	return home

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

func test_the_wards_cabin_offers_hauling_only_at_dusk() -> void:
	var ward: Ward = (load("res://world/ward.tscn") as PackedScene).instantiate()
	place.add_child(ward)
	ward._start_game(true)
	ward.open_menu(CabinMenu.new(ward))
	assert_array(ward.menu.options.map(func(o: Dictionary) -> String: return o.id)).contains(["haul"])
	GameState.hour = 10.0
	ward.open_menu(CabinMenu.new(ward))
	assert_array(ward.menu.options.map(func(o: Dictionary) -> String: return o.id)).not_contains(["haul"])

func test_casting_off_by_day_puts_to_sea_at_dusk() -> void:
	var home := _home()
	home._start_game(true)
	GameState.hour = 10.0
	home.open_menu(home.cabin_menu())
	home.current_menu.choose("haul")
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_bool(await _until(func() -> bool: return _only_child() is NightOut)).is_true()
	assert_int(place.get_child_count()).is_equal(1)

func test_tying_up_wakes_at_home_with_the_finds_on_deck() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var day := GameState.day
	var credits := GameState.credits
	out.night.results.append({"name": "Tin trunk", "condition": 1.0, "worth": 20, "fetched": 20})
	out._tie_up()
	GameState.load_from_disk()
	assert_int(GameState.haul_value()).is_equal(20)
	assert_int(GameState.day).is_equal(day + 1)
	assert_bool(await _until(func() -> bool: return _only_child() is Home)).is_true()
	var home := _only_child() as Home
	assert_int(home.mode).is_not_equal(Zone.Mode.TITLE)
	assert_int(home.haul_on_deck.get_child_count()).is_equal(1)
	assert_str(home._wake_line("morning")).contains("Hex buys salvage.")
	assert_int(GameState.credits).is_equal(credits)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)

func test_a_treasure_comes_home_on_the_tug_and_is_never_in_the_haul() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	assert_bool(GameState.is_first_night()).is_true()
	out.night.results.append({"name": "Star globe", "treasure": "star_globe", "condition": 1.0, "worth": 0, "fetched": 0})
	out._tie_up()
	GameState.load_from_disk()
	assert_array(GameState.haul).is_empty()
	assert_dict(GameState.treasures).is_equal({"star_globe": Treasures.ABOARD})
	assert_bool(GameState.is_first_night()).is_false()

func test_the_first_night_hides_a_missing_item_nearest_home() -> void:
	var out := _night_out()
	var nearest := out.night.lying[0]
	for it in out.night.lying:
		if it.at.length() < nearest.at.length():
			nearest = it
	assert_str(Treasures.record(nearest.thing.treasure).get("kind", "")).is_equal(Treasures.ITEM)

func test_giving_up_goes_back_to_the_same_dusk_with_nothing() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var day := GameState.day
	var credits := GameState.credits
	out.night.results.append({"name": "Trunk", "condition": 1.0, "worth": 20, "fetched": 20})
	out.night.results.append({"name": "Star globe", "treasure": "star_globe", "condition": 1.0, "worth": 0, "fetched": 0})
	out._open_the_menu()
	out._on_chosen("give_up")
	assert_bool(await _until(func() -> bool: return _only_child() is Home)).is_true()
	assert_int((_only_child() as Home).mode).is_equal(Zone.Mode.WALK)
	assert_int(GameState.day).is_equal(day)
	assert_int(GameState.credits).is_equal(credits)
	assert_array(GameState.haul).is_empty()
	assert_dict(GameState.treasures).is_empty()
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

func test_what_hex_fitted_goes_out_with_you() -> void:
	GameState.upgrades = {"hold": 2, "haul_winch": 2, "lamp": 2}
	var out := _night_out()
	assert_int(out.night.hold).is_equal(NightOut.STOWED_AT.size())
	assert_float(out.night.lifts).is_greater(1.0)
	assert_float(out.night.knocks).is_less(1.0)
	assert_float(out.look.beam_reach).is_greater(62.0)
	for it in out.night.lying:
		var shown := out.look.still.filter(func(still: Vector4) -> bool: return Vector2(still.x, still.y).is_equal_approx(it.at))
		assert_float(shown[0].w).is_equal(1.0 if it.thing.treasure != "" else 0.0)

func test_without_the_best_lamp_nothing_gives_a_treasure_away() -> void:
	GameState.upgrades = {"lamp": 1}
	var out := _night_out()
	assert_bool(out.look.still.all(func(still: Vector4) -> bool: return still.w == 0.0)).is_true()

func test_the_first_night_says_how_to_drive_all_the_way_and_later_ones_only_by_home() -> void:
	var out := _night_out()
	var driving := [["THROTTLE", "Go"], ["ASTERN", "Slow down"], ["STICK", "Steer"]]
	await _until(func() -> bool: return not out.fx.is_busy())
	out.barge.position = Vector3(-200, 0, 65)
	out._offer()
	assert_array(out.hud.prompts.prompts).contains(driving)
	GameState.set_flag(GameState.HAS_HAULED)
	out._offer()
	assert_array(out.hud.prompts.prompts).not_contains(driving)
	out.barge.position = Vector3.ZERO
	out._offer()
	assert_array(out.hud.prompts.prompts).contains(driving)
