extends GameSuite
# Home, played without a controller: walk up to people, buy, sleep, cast off

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)

func after_test() -> void:
	Input.action_release("act")
	super()

func _go_to(id: String) -> void:
	var at: Vector3 = RooftopPlan.PEOPLE[id][0]
	home.walk_map.near_y = at.y
	for reach: float in [1.2, 1.6, 2.0, 2.4]:
		for i in 16:
			var p := Vector2(at.x, at.z) + Vector2.from_angle(i * TAU / 16.0) * reach
			if home.walk_map.can_stand(p):
				home.walker.place(home.walk_map, Vector3(p.x, at.y, p.y), atan2(p.x - at.x, p.y - at.z))
				return

func _press_act_on(id: String) -> void:
	_go_to(id)
	var target := home.walking.target_now()
	assert_str(target.get("id", "")).is_equal(id)
	target.do.call()

func _rows() -> Array:
	return home.menu.options.map(func(option: Dictionary) -> String: return option.id)

func _said() -> String:
	return " ".join(home.dialogue.lines.map(func(line: Dictionary) -> String: return line.text))

func test_a_new_game_starts_on_foot_by_your_tug() -> void:
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_bool(home.walker.visible).is_true()
	assert_str(home.walking.target_now().get("id", "")).is_equal("tug")

func test_everyone_can_be_talked_to() -> void:
	for id: String in RooftopPlan.PEOPLE:
		_press_act_on(id)
		assert_int(home.mode).override_failure_message(id).is_equal(Zone.Mode.DIALOGUE)
		home.dialogue.finished.emit()
		home._resume_free()

func test_the_talk_shot_sees_everyone() -> void:
	for id: String in RooftopPlan.PEOPLE:
		_press_act_on(id)
		var eye := home.camera_rig.target(CameraRig.Shot.TALK)
		var head: Vector3 = RooftopPlan.PEOPLE[id][0] + Vector3(0, 1.4, 0)
		var seen := (-eye.basis.z).angle_to(head - eye.origin)
		assert_float(seen).override_failure_message("%s is out of the picture" % id).is_less(0.6)
		home.dialogue.finished.emit()
		home._resume_free()

func test_nobody_offers_a_job_that_cant_be_done_here() -> void:
	for visit in 3:
		for id: String in RooftopPlan.PEOPLE:
			_press_act_on(id)
			home.dialogue.finished.emit()
			home._resume_free()
	assert_dict(GameState.jobs).is_empty()
	assert_array(Parked.relay_scripts()).is_empty()

func test_hex_sells_only_what_helps_at_sea() -> void:
	home.open_menu(ShopMenu.new(home, "hex"))
	assert_array(_rows()).is_equal(["buy:engine", "buy:hold", "buy:haul_winch", "buy:lamp", "back"])
	GameState.credits = 1000
	home.current_menu.choose("buy:engine")
	assert_int(Upgrades.level(GameState.upgrades, "engine")).is_equal(1)
	assert_float(home.barge.max_speed).is_equal(9.0)

func _finds(count: int) -> Array:
	var finds := []
	for i in count:
		finds.append({"name": SalvageThing.records()[i].name, "worth": 20, "fetched": 10 + i, "condition": 0.5})
	return finds

func test_hex_buys_the_haul_and_then_offers_tug_work() -> void:
	GameState.haul = _finds(2)
	home.open_menu(home.local_menu("hex"))
	assert_array(_rows()).is_equal(["sell_haul", "work", "leave"])
	assert_str(home.menu.options[0].desc).contains("%s, 50%% intact: 11 CR" % GameState.haul[1].name)
	home.current_menu.choose("sell_haul")
	assert_int(GameState.credits).is_equal(21)
	assert_array(_rows()).is_equal(["work", "leave"])
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(21)
	assert_array(GameState.haul).is_empty()

func test_a_big_haul_lists_the_latest_and_counts_the_rest() -> void:
	GameState.haul = _finds(6)
	home.open_menu(home.local_menu("hex"))
	assert_str(home.menu.options[0].value).is_equal("+75 CR")
	assert_str(home.menu.options[0].desc).contains("And 2 more.")
	assert_str(home.menu.options[0].desc).not_contains(GameState.haul[0].name)

func test_finds_lie_on_the_tug_until_theyre_sold() -> void:
	assert_object(home.haul_on_deck).is_null()
	GameState.haul = _finds(6)
	GameState.changed.emit()
	assert_int(home.haul_on_deck.get_child_count()).is_equal(Home.HAUL_AT.size())
	GameState.sell_haul()
	assert_int(home.haul_on_deck.get_child_count()).is_equal(0)

func test_a_find_the_game_no_longer_has_still_sells() -> void:
	GameState.haul = [{"name": "Gone since", "worth": 30, "fetched": 25, "condition": 0.8}] + _finds(1)
	GameState.changed.emit()
	assert_int(home.haul_on_deck.get_child_count()).is_equal(1)
	assert_int(GameState.sell_haul()).is_equal(35)

func test_talking_to_an_owner_returns_what_they_lost_for_nothing() -> void:
	for id: String in RooftopPlan.PEOPLE:
		var lost := Treasures.item_of(id)
		GameState.treasures[lost] = Treasures.ABOARD
		GameState.changed.emit()
		assert_int(home.haul_on_deck.get_child_count()).is_equal(1)
		_press_act_on(id)
		assert_str(_said()).override_failure_message(id).contains(HomeTalk.data().people[id].thanks[0])
		assert_bool(Treasures.is_home(GameState.treasures, lost)).is_true()
		assert_int(home.haul_on_deck.get_child_count()).is_equal(0)
		assert_array(home.keepsakes.shown()).contains([lost])
		home.dialogue.finished.emit()
		home._resume_free()
	assert_int(GameState.credits).is_equal(0)
	GameState.load_from_disk()
	assert_int(Treasures.how_many_home(GameState.treasures, Treasures.ITEM)).is_equal(6)

func test_returned_things_leave_everyone_in_reach_and_nobody_stuck() -> void:
	for lost in Treasures.ids(Treasures.ITEM):
		var at: Vector3 = RooftopPlan.KEEPSAKES[lost][0]
		if RooftopPlan.KEEPSAKES[lost][2] > 0.0:
			home.walker.place(home.walk_map, at, 0.0)
		GameState.hand_over(lost)
		home.walk_map.near_y = home.walker.position.y
		assert_bool(home.walk_map.can_stand(Vector2(home.walker.position.x, home.walker.position.z))).override_failure_message(lost).is_true()
	for id: String in RooftopPlan.PEOPLE:
		_press_act_on(id)
		home._resume_free()

func test_a_new_game_clears_the_roof() -> void:
	GameState.hand_over("star_globe")
	home._start_game(true)
	assert_array(home.keepsakes.shown()).is_empty()

func test_what_somebody_lost_lies_on_the_tug_ahead_of_salvage() -> void:
	GameState.haul = _finds(6)
	GameState.treasures["star_globe"] = Treasures.ABOARD
	GameState.changed.emit()
	assert_int(home.haul_on_deck.get_child_count()).is_equal(Home.HAUL_AT.size())
	assert_str(home._on_the_tug()[0]).is_equal("Star globe")
	assert_str(home._wake_line("morning")).contains("Somebody up here lost something")

func test_the_day_waits_for_you() -> void:
	GameState.hour = Clock.DAY_START
	for i in 600:
		home._process(1.0 / 60.0)
	assert_float(GameState.hour).is_equal(Clock.DAY_START)

func test_the_tug_always_offers_the_sea_and_a_bed() -> void:
	for hour: float in [7.0, 13.0, 18.0]:
		GameState.hour = hour
		home.open_menu(home.cabin_menu())
		assert_array(_rows()).is_equal(["haul", "rest", "catalogue", "close"])

func test_resting_shuts_the_menu_and_brings_dusk() -> void:
	GameState.hour = 10.0
	home.open_menu(home.cabin_menu())
	home.current_menu.choose("rest")
	for i in 600:
		await get_tree().process_frame
	assert_bool(home.menu.is_open()).is_false()
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

func test_a_shop_opened_from_the_tug_goes_back_to_the_tug() -> void:
	home.open_menu(home.cabin_menu())
	home.current_menu.choose("catalogue")
	home.current_menu.back()
	assert_object(home.current_menu).is_instanceof(TugMenu)
	assert_str(home.menu.options[home.menu.selected].id).is_equal("catalogue")

func test_rui_has_nothing_to_sell() -> void:
	_press_act_on("rui")
	home.dialogue.finished.emit()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

func test_pausing_offers_only_settings_and_the_way_out() -> void:
	GameState.hand_over("star_globe")
	home.open_menu(PauseMenu.new(home))
	assert_str(home.menu.sub_label.text).contains("RETURNED 1 OF 6")
	assert_str(home.menu.sub_label.text).contains("SIGNS LIT 0 OF 6")
	assert_array(_rows()).is_equal(["resume", "settings", "title", "quit"])

func test_settings_leave_out_the_reel_and_the_terminal() -> void:
	var settings := SettingsMenu.new(home)
	var offered := []
	for i in SettingsMenu.Group.size():
		home.open_menu(settings)
		offered.append_array(_rows())
		settings.tab(1)
	assert_array(offered).contains(["music", "quality", "rumble", "winch_toggle", "text_size", "brisk_walk"])
	for id: String in SettingsMenu.OLD_GAME_ROWS:
		assert_array(offered).not_contains([id])

func test_back_from_the_buttons_lands_on_the_row_it_came_from() -> void:
	home.open_menu(RemapMenu.new(home))
	assert_array(_rows()).not_contains(["fish_log", "rest"])
	home.current_menu.back()
	assert_str(home.menu.options[home.menu.selected].id).is_equal("remap")
	home.current_menu.back()
	assert_str(home.menu.options[home.menu.selected].id).is_equal("settings")

func test_the_ship_log_button_does_nothing_at_home() -> void:
	home.walker.place(home.walk_map, Vector3(0.6, RooftopPlan.DECK_Y, 5.6), 0.0)
	Input.action_press("fish_log")
	home._process(1.0 / 60.0)
	Input.action_release("fish_log")
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_str(home.hud.prompt_label.text).not_contains("log")


func test_the_ward_isnt_parked_once_home_is_gone() -> void:
	assert_bool(Parked.is_on).is_true()
	remove_child(home)
	assert_bool(Parked.is_on).is_false()
	add_child(home)
