extends GameSuite
# Characterisation tests: they pin how the ward behaves today, before it is split into a camera rig, mode
# controllers and one object per menu (migration plan F5-F8). They drive the game the way a player does, by
# pressing actions and picking menu rows, and check what ends up on screen and in the save, so they keep passing
# whatever happens to the ward's insides. The quit rows aren't covered: picking one ends the test run.

const MAX_CUT_FRAMES := 600

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()

# --- How the tests play ---

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _wait_for_cut() -> void:
	for frame in MAX_CUT_FRAMES:
		if not ward.fx.is_busy():
			break
		await runner.simulate_frames(1)

# Waits for a cut that is about to start (the shutter starts open, so it isn't busy on its first frame), then for
# it to open again
func _wait_for_cut_to_start_and_finish() -> void:
	for frame in 30:
		if ward.fx.is_busy():
			break
		await runner.simulate_frames(1)
	await _wait_for_cut()
	if ward.mode == Ward.Mode.HINT:  # A first-time hint card came up with the cut: put it away, with no time passing
		ward.mode_controllers[Ward.Mode.HINT].put_away()

func _start_new_game() -> void:
	await _press("act")  # Press start
	await _press("act")  # New game, the first row with no save
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func _menu_heading() -> String:
	return ward.menu.title_label.text if ward.menu.is_open() else ""

func _option_ids() -> Array:
	return ward.menu.options.map(func(option: Dictionary) -> String: return option.id)

func _option(id: String) -> Dictionary:
	for option: Dictionary in ward.menu.options:
		if option.id == id:
			return option
	return {}

func _choose(id: String) -> void:
	var index := _option_ids().find(id)
	assert_int(index).override_failure_message("no row '%s' in %s %s" % [id, _menu_heading(), _option_ids()]).is_not_equal(-1)
	ward.menu.select(index)
	await _press("act")

func _finish_dialogue() -> void:
	while ward.mode == Ward.Mode.DIALOGUE:
		ward.dialogue.text_label.visible_characters = -1
		ward.dialogue.advance()
	await runner.simulate_frames(1)

func _visit(local: String) -> void:
	ward.talk_to(local)
	await _finish_dialogue()

# --- The title ---

func test_the_title_starts_a_new_game_and_continues_a_saved_one() -> void:
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	assert_bool(ward.title.visible).is_true()
	assert_bool(ward.hud.visible).is_false()
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["new", "quit"])
	await _start_new_game()
	assert_bool(ward.title.visible).is_false()
	assert_bool(ward.hud.visible).is_true()
	assert_int(GameState.day).is_equal(1)
	assert_vector(ward.barge.position).is_equal(WardPlaces.BARGE_START)
	# Sail away, earn something, then save and go to the title from the pause menu
	ward.barge.position = WardPlaces.SPOTS.canal
	GameState.credits = 77
	await _press("pause")
	await _choose("title")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	assert_vector(ward.barge.position).is_equal(WardPlaces.BARGE_START)
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["continue", "new", "quit"])
	# Continue loads the save
	GameState.credits = 0
	await _press("act")
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_int(GameState.credits).is_equal(77)

func test_an_old_save_offers_a_new_game_and_keeps_a_copy() -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "credits": 5, "day": 9}))
	file.close()
	GameState.load_from_disk()
	ward.go_to_title()
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["new", "quit"])
	assert_str(ward.title.note).is_equal(Ward.OLD_SAVE_NOTE)
	await _start_new_game()
	var backup := GameState.old_save_path()
	assert_bool(FileAccess.file_exists(backup)).is_true()
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(backup)).day)).is_equal(9)
	assert_int(GameState.day).is_equal(1)
	# Back at the title, the new save continues and the note has gone
	ward.go_to_title()
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["continue", "new", "quit"])
	assert_str(ward.title.note).is_empty()
	DirAccess.remove_absolute(backup)

# Title rows are picked by id, so a test reads the same whatever order the rows come in
func _choose_on_title(id: String) -> void:
	var ids: Array = ward.title.options.map(func(option: Dictionary) -> String: return option.id)
	assert_int(ids.find(id)).override_failure_message("no title row '%s' in %s" % [id, ids]).is_not_equal(-1)
	ward.title.selected = ids.find(id)
	await _press("act")

func _save_on_disk() -> String:
	return FileAccess.get_file_as_string(GameState.save_file_path)

func test_new_game_over_a_save_asks_first_and_never_mind_keeps_it() -> void:
	GameState.credits = 250
	GameState.day = 6
	GameState.save()
	GameState.load_from_disk()
	ward.go_to_title()
	var previous_save := _save_on_disk()
	await _press("act")  # Press start
	await _choose_on_title("new")
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	assert_str(ward.title.note).is_equal(Ward.START_OVER_NOTE)
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["never_mind", "start_over"])
	assert_int(ward.title.selected).is_equal(0)  # The safe row is the one under the thumb
	await _press("act")  # Never mind
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["continue", "new", "quit"])
	assert_str(ward.title.note).is_empty()
	assert_str(_save_on_disk()).is_equal(previous_save)
	assert_int(GameState.day).is_equal(6)

func test_back_on_the_start_over_question_is_never_mind() -> void:
	GameState.save()
	GameState.load_from_disk()
	ward.go_to_title()
	await _press("act")
	await _choose_on_title("new")
	await _press("back")
	assert_array(ward.title.options.map(func(option: Dictionary) -> String: return option.id)).is_equal(["continue", "new", "quit"])

func test_starting_over_resets_and_keeps_the_old_save_aside() -> void:
	GameState.credits = 250
	GameState.day = 6
	GameState.save()
	GameState.load_from_disk()
	ward.go_to_title()
	await _press("act")
	await _choose_on_title("new")
	await _choose_on_title("start_over")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_int(GameState.day).is_equal(1)
	assert_int(GameState.credits).is_equal(0)
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.previous_save_path()))
	assert_int(int(kept.day)).is_equal(6)

func test_going_to_the_title_from_ashore_brings_the_fisher_back_aboard() -> void:
	await _start_new_game()
	ward.shore.go("jetty")
	await _press("pause")
	assert_str(_menu_heading()).is_equal("PAUSED")
	await _choose("title")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.TITLE)
	assert_str(ward.shore.dock).is_equal("")
	assert_bool(ward.walker.visible).is_false()

# --- Transitions ---

func _wait_for_blink() -> void:
	for frame in 30:
		if ward.fx.is_blinking():
			break
		await runner.simulate_frames(1)
	assert_bool(ward.fx.is_blinking()).override_failure_message("no blink").is_true()
	await _wait_for_cut()

func _at_ruis_door() -> void:
	ward.shore.go("jetty")
	ward.walker.place(ward.builder.walk_map, WardPlaces.rui_door(), 0.0)

func test_the_shop_door_blinks_with_a_swell_both_ways() -> void:
	await _start_new_game()
	_at_ruis_door()
	Audio.clear_cue_history()
	await _press("act")
	assert_array(Audio.cue_history).contains(["swell"])
	await _wait_for_blink()
	assert_bool(ward.shore.inside).is_true()
	ward.walker.place(ward.builder.shop_map, WardShop.at(WardShop.DOOR), 0.0)
	await _press("act")
	await _wait_for_blink()
	assert_bool(ward.shore.inside).is_false()

func test_a_blink_is_over_in_a_quarter_second() -> void:
	await _start_new_game()
	_at_ruis_door()
	await _press("act")
	var frames := 0
	while ward.fx.is_busy() and frames < 120:
		await runner.simulate_frames(1)
		frames += 1
	assert_int(frames).is_less_equal(int(ScreenFx.BLINK_SECONDS * 60) + 4)

func test_a_press_during_a_transition_arrives_after_it() -> void:
	await _start_new_game()
	_at_ruis_door()
	await _press("act")
	for frame in 30:
		if ward.fx.past_cover():
			break
		await runner.simulate_frames(1)
	assert_bool(ward.fx.past_cover()).is_true()
	runner.simulate_action_press("fish_log")
	await runner.simulate_frames(1)
	runner.simulate_action_release("fish_log")
	assert_bool(ward.fx.is_busy()).is_true()
	await _wait_for_cut()
	await runner.simulate_frames(2)
	assert_int(ward.mode).is_equal(Ward.Mode.LOG)

# --- The pause menu ---

func test_the_pause_menu_rows_and_where_each_one_goes() -> void:
	await _start_new_game()
	await _press("pause")
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	assert_str(_menu_heading()).is_equal("PAUSED")
	assert_array(_option_ids()).is_equal(["resume", "log", "friends", "settings", "title", "quit"])
	assert_bool(ward.dim.visible).is_true()
	assert_bool(ward.hud.visible).is_true()
	# Resume goes back to the water
	await _choose("resume")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.menu.is_open()).is_false()
	assert_bool(ward.dim.visible).is_false()
	# The friends row just reopens the menu
	await _press("pause")
	await _choose("friends")
	assert_str(_menu_heading()).is_equal("PAUSED")
	# Settings opens its own menu, and back returns to the pause menu on the settings row
	await _choose("settings")
	assert_str(_menu_heading()).is_equal("SETTINGS")
	await _press("back")
	assert_str(_menu_heading()).is_equal("PAUSED")
	assert_int(ward.menu.selected).is_equal(ZoneMenu.row_of("settings", ward.menu.options))
	# The ship log, and back out of it to the water
	await _choose("log")
	assert_int(ward.mode).is_equal(Ward.Mode.LOG)
	assert_bool(ward.ship_log.visible).is_true()
	assert_bool(ward.menu.is_open()).is_false()
	assert_bool(ward.hud.visible).is_false()
	await _press("back")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.ship_log.visible).is_false()

func test_back_and_pause_both_close_the_pause_menu() -> void:
	await _start_new_game()
	await _press("pause")
	await _press("back")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.menu.is_open()).is_false()
	await _press("pause")
	await _press("pause")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_menus_opened_ashore_go_back_to_walking() -> void:
	await _start_new_game()
	ward.shore.go("home")
	await _press("pause")
	await _choose("resume")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	await _press("fish_log")
	assert_int(ward.mode).is_equal(Ward.Mode.LOG)
	await _press("fish_log")
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)

# --- The ship log ---

func test_the_log_is_read_with_the_pad_alone() -> void:
	await _start_new_game()
	JobBook.open_job(GameState.jobs, "job_1")
	GameState.dive_found = {"drain": {"job1_letter": [], "job1_filter_log": []}}
	await _press("fish_log")
	assert_str(ward.ship_log.page.tab_title()).is_equal("JOBS")
	await _press("move_right")
	assert_str(ward.ship_log.page.tab_title()).is_equal("RECORDS")
	await _press("move_down")
	assert_int(ward.ship_log.page.selected).is_equal(1)
	await _press("move_left")
	assert_str(ward.ship_log.page.tab_title()).is_equal("JOBS")
	await _press("back")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_holding_down_runs_through_the_log() -> void:
	await _start_new_game()
	ward.ship_log.show_page(FishLog)
	await _press("fish_log")
	runner.simulate_action_press("move_down")
	await runner.simulate_frames(60)
	runner.simulate_action_release("move_down")
	assert_int(ward.ship_log.page.selected).is_between(5, 12)

# --- The cabin ---

func test_the_cabin_without_a_tank_rests_and_orders_decor() -> void:
	await _start_new_game()
	await _press("rest")
	assert_str(_menu_heading()).is_equal("CABIN")
	assert_array(_option_ids()).is_equal(["rest", "haul", "catalogue", "terminal", "close"])
	# The catalogue, a piece of decor delivered by drone, and back to the cabin
	GameState.credits = 100
	await _choose("catalogue")
	assert_str(_menu_heading()).is_equal("JUNK AND JOY")
	await _choose("buy:lanterns")
	assert_bool(GameState.owns("lanterns")).is_true()
	assert_int(GameState.credits).is_equal(60)
	assert_str(_menu_heading()).is_equal("JUNK AND JOY")
	await _choose("back")
	assert_str(_menu_heading()).is_equal("CABIN")
	assert_int(ward.menu.selected).is_equal(0)
	# Back outside
	await _choose("close")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.menu.is_open()).is_false()

func test_resting_in_the_cabin_turns_the_day_over_and_saves() -> void:
	await _start_new_game()
	assert_float(GameState.hour).is_greater_equal(18.0)
	await _press("rest")
	assert_str(_option("rest").text).is_equal("Skip tonight")  # A new game opens at dusk
	await _choose("rest")
	assert_bool(ward.menu.is_open()).is_false()
	await _wait_for_cut_to_start_and_finish()
	assert_int(GameState.day).is_equal(2)
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	GameState.day = 0
	GameState.load_from_disk()
	assert_int(GameState.day).is_equal(2)
	# In the day, the cabin offers a rest until dusk
	await _press("rest")
	assert_str(_option("rest").text).is_equal("Rest until dusk")

func test_falling_asleep_dims_the_cabin_lamp_and_wakes_on_the_cabin() -> void:
	await _start_new_game()
	var lamp: float = ward.barge.cabin_lamp.light_energy
	await _press("rest")
	await _choose("rest")
	await runner.simulate_frames(50)
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.REST)
	assert_float(ward.barge.cabin_lamp.light_energy).is_less(lamp * 0.7)
	assert_bool(Ambience.indoors).is_true()  # The rain on the roof
	await _wait_for_cut()
	assert_int(GameState.day).is_equal(2)
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.REST)
	assert_float(ward.barge.cabin_lamp.light_energy).is_equal_approx(lerpf(1.6, 0.9, ward._daylight), 0.001)
	assert_bool(Ambience.indoors).is_false()
	await runner.simulate_frames(int(Ward.REST_WAKE_SECONDS * 60) + 2)
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.REST)  # The first morning's hint card holds it
	ward.mode_controllers[Ward.Mode.HINT].put_away()
	await runner.simulate_frames(int(Ward.REST_WAKE_SECONDS * 60) + 2)
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.SAIL)

func test_steering_ends_the_waking_shot() -> void:
	await _start_new_game()
	await _press("rest")
	await _choose("rest")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.REST)
	runner.simulate_action_press("move_up")
	await runner.simulate_frames(2)
	runner.simulate_action_release("move_up")
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.SAIL)

func test_a_day_ends_at_dusk_with_a_night_at_a_spot_free_to_roam_then_sleep() -> void:
	await _start_new_game()
	await _press("rest")
	await _choose("rest")  # Skip the first night, to start from a morning
	await _wait_for_cut_to_start_and_finish()
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)
	# By day a spot is for fishing
	ward.barge.position = WardPlaces.SPOTS.canal
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Fish at Neon Canal"])
	# The day runs out and dusk holds
	GameState.advance_time(GameState.SECONDS_PER_HOUR * 20)
	await await_idle_frame()
	assert_float(GameState.hour).is_equal(Clock.DUSK_START)
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Spend the night at Neon Canal"])
	# Choosing the spot starts the night there, and the barge stays free
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	assert_str(GameState.night_site).is_equal("canal")
	assert_float(GameState.hour).is_greater_equal(Clock.NIGHT_START)
	assert_bool(ward.barge.can_move).is_true()
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Use the terminal"])  # Data by night
	# The night is for roaming too: ashore and back aboard, still free
	ward.shore.go("jetty")
	ward.shore.board()
	assert_bool(ward.barge.can_move).is_true()
	# Sleeping ends the night
	await _press("rest")
	assert_str(_option("rest").text).is_equal("Sleep until morning")
	await _choose("rest")
	await _wait_for_cut_to_start_and_finish()
	assert_int(GameState.day).is_equal(3)
	assert_float(GameState.hour).is_equal(7.0)
	assert_str(GameState.night_site).is_empty()
	assert_bool(ward.barge.can_move).is_true()

func test_the_cabin_with_a_tank_stocks_the_tank() -> void:
	await _start_new_game()
	GameState.upgrades["tank"] = 1
	GameState.record_catch("chrome_carp", 2.0)
	await _press("rest")
	assert_array(_option_ids()).is_equal(["rest", "haul", "tank", "catalogue", "terminal", "close"])
	# The aquarium: in from the cooler, out into the canal
	await _choose("tank")
	assert_str(_menu_heading()).is_equal("AQUARIUM")
	await _choose("stock:0")
	assert_int(GameState.tank.size()).is_equal(1)
	assert_int(GameState.cooler.size()).is_equal(0)
	await _press("move_right")  # The let-go tab
	await _choose("free:0")
	assert_int(GameState.tank.size()).is_equal(0)
	assert_array(_option_ids()).is_equal(["none", "back"])
	await _choose("back")
	assert_str(_menu_heading()).is_equal("CABIN")
	assert_int(ward.menu.selected).is_equal(1)
	# Back out of the catalogue lands on its row too
	await _choose("catalogue")
	await _press("back")
	assert_str(_menu_heading()).is_equal("CABIN")
	assert_int(ward.menu.selected).is_equal(2)
	# And back from the tank with the button
	await _choose("tank")
	await _press("back")
	assert_str(_menu_heading()).is_equal("CABIN")

# --- Auntie Rui ---

func test_rui_introduces_herself_once_then_opens_her_stall() -> void:
	await _start_new_game()
	ward.talk_to("rui")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	assert_array(_option_ids()).is_equal(["sell", "gear", "bait", "gift", "chat", "leave"])
	assert_bool(_option("sell").enabled).is_false()
	assert_bool(_option("gift").enabled).is_false()
	await _choose("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	# The second visit goes straight to the stall
	ward.talk_to("rui")
	assert_int(ward.mode).is_equal(Ward.Mode.MENU)
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")

# The HUD's credits count up or down to a new total; under a shop menu, which shows its own, they match it at once
func test_the_hud_credits_match_a_shop_menu_at_once() -> void:
	await _start_new_game()
	GameState.credits = 648
	await runner.simulate_frames(1)
	ward.open_menu(RuiMenu.new(ward))
	await runner.simulate_frames(1)
	assert_int(ward.hud.shown_credits()).is_equal(648)
	GameState.credits = 640  # Something bought
	await runner.simulate_frames(1)
	assert_int(ward.hud.shown_credits()).is_equal(640)

# Past the crane the card names the Floodgate, not the ward you're leaving
func test_sailing_up_the_far_water_names_the_floodgate() -> void:
	await _start_new_game()
	ward.barge.position = Vector3(26, 0, -44)
	await runner.simulate_frames(3)
	assert_str(ward.hud.place_name).is_equal("The Floodgate")
	assert_str(ward.hud.place_kana).is_equal(Hud.PLACE_KANA.floodgate)

func test_rui_buys_the_cooler_and_chats() -> void:
	await _start_new_game()
	await _visit("rui")
	await _choose("leave")
	GameState.record_catch("chrome_carp", 2.0)
	await _visit("rui")
	assert_bool(_option("sell").enabled).is_true()
	await _choose("sell")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_int(GameState.cooler.size()).is_equal(0)
	assert_int(GameState.credits).is_greater(0)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	await _choose("chat")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")

func test_rui_gear_shop_sells_with_a_word_and_backs_out_to_her_stall() -> void:
	await _start_new_game()
	await _visit("rui")
	GameState.credits = 200
	await _choose("gear")
	assert_str(_menu_heading()).is_equal("TACKLE AND GEAR")
	await _choose("buy:rod")
	assert_bool(GameState.owns("rod")).is_true()
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)  # Rui says something about it
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("TACKLE AND GEAR")
	await _choose("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	assert_int(ward.menu.selected).is_equal(1)
	await _choose("gear")
	await _press("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")

func test_rui_bait_and_gift_menus_back_out_to_her_stall() -> void:
	await _start_new_game()
	await _visit("rui")
	await _choose("bait")
	assert_str(_menu_heading()).is_equal("BAIT")
	await _choose("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	await _choose("bait")
	await _press("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	GameState.record_catch("chrome_carp", 2.0)
	await _choose("leave")
	await _visit("rui")
	await _choose("gift")
	assert_str(_menu_heading()).is_equal("GIVE A GIFT")
	await _choose("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")
	await _choose("gift")
	await _press("back")
	assert_str(_menu_heading()).is_equal("BAIT & NOODLES")

# --- Hex ---

func test_hex_workshop_rows_and_where_each_one_goes() -> void:
	await _start_new_game()
	ward.talk_to("hex")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	assert_array(_option_ids()).is_equal(["work", "gift", "chat", "leave"])
	# Barge work: she has a word about what she fits, then the shop reopens. It means to keep the row, but the
	# first row isn't kept, so with 100 CR left and nothing affordable the highlight falls to Back
	GameState.credits = 400
	await _choose("work")
	assert_str(_menu_heading()).is_equal("BARGE WORK")
	assert_int(_option_ids().find("buy:engine")).is_equal(0)
	await _choose("buy:engine")
	assert_bool(GameState.owns("engine")).is_true()
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("BARGE WORK")
	assert_int(ward.menu.selected).is_equal(_option_ids().find("back"))
	await _choose("back")
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	await _choose("work")
	await _press("back")
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	# Chat, then back to her menu
	await _choose("chat")
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	await _choose("leave")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_hex_takes_a_gift_and_the_gift_menu_backs_out_to_her() -> void:
	await _start_new_game()
	await _visit("hex")
	await _choose("leave")
	GameState.record_catch("chrome_carp", 2.0)
	GameState.record_catch("chrome_carp", 2.5)
	await _visit("hex")
	await _choose("gift")
	assert_str(_menu_heading()).is_equal("GIVE A GIFT")
	await _choose("back")
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	await _choose("gift")
	await _press("back")
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	# The biggest fish comes first, and two of a kind at the same stars share one row
	await _choose("gift")
	assert_array(_option_ids()).is_equal(["give_1", "back"])
	await _choose("give_1")
	assert_int(GameState.cooler.size()).is_equal(1)
	assert_int(GameState.friendship.hex).is_greater(0)
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	assert_bool(_option("gift").enabled).is_false()  # One gift a day

# --- Fishing ---

func test_at_dusk_the_rusty_outboard_cant_hold_a_night_at_the_floodgate() -> void:
	await _start_new_game()  # A new game opens at dusk
	ward.barge.position = WardPlaces.SPOTS.floodgate
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Needs a Rebuilt outboard"])
	await _press("act")
	await runner.simulate_frames(30)
	assert_str(GameState.night_site).is_empty()
	assert_str(ward.hud.toast_label.text).contains("Rebuilt outboard")
	# With the engine Hex rebuilds, the barge holds there for the night
	GameState.upgrades["engine"] = 1
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Spend the night at The Floodgate"])
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	assert_str(GameState.night_site).is_equal("floodgate")

func test_the_first_night_moored_gives_the_dive_hint_and_later_nights_dont() -> void:
	await _start_new_game()
	ward.barge.position = WardPlaces.SPOTS.canal
	await ward.start_night("canal")
	assert_str(ward.hint_card.body_label.text).contains("SIGNAL TRACE")
	await _press("act")
	GameState.night_site = ""
	GameState.night_dive = null
	GameState.hour = Clock.DUSK_START
	await ward.start_night("canal")
	assert_bool(ward.hint_card.visible).is_false()
	assert_str(ward.hud.toast_label.text).not_contains("SIGNAL TRACE")

func test_stepping_back_with_a_new_job_points_to_the_board_once() -> void:
	await _start_new_game()
	JobBook.open_job(GameState.jobs, "job_1")
	ward.tell_or_resume()
	assert_str(ward.hint_card.body_label.text).contains("BOARD")
	await _press("act")
	ward.tell_or_resume()
	assert_bool(ward.hint_card.visible).is_false()

func test_at_night_the_quays_are_open() -> void:
	await _start_new_game()
	ward.barge.position = WardPlaces.DOCKS.drain.barge
	GameState.start_night("drain")
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Step ashore at Raft Garden"])

func test_tonights_dive_is_only_at_tonights_site() -> void:
	await _start_new_game()
	GameState.start_night("drain")
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.velocity = Vector3.ZERO
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Fish at Neon Canal"])  # Another spot is for fishing
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("act")
	assert_bool(ward.terminal.app_open()).is_false()
	assert_str(ward.terminal.status_label.text).contains("Sail back")

func _moor_for_the_night(site: String) -> void:
	await _start_new_game()
	ward.barge.position = WardPlaces.SPOTS[site]
	ward.barge.velocity = Vector3.ZERO
	GameState.start_night(site)
	await await_idle_frame()

func _finish_tonights_dive() -> void:
	while not GameState.night_dive.is_over():
		GameState.night_dive.begin_haul()
		GameState.night_dive.haul.outcome = HaulSim.CLEAN
		GameState.night_dive.haul.phase = HaulSim.DONE
		GameState.record_landing(GameState.night_dive.finish_haul())
	await await_idle_frame()

func test_the_nights_mooring_can_be_fished_once_its_dive_is_done() -> void:
	await _moor_for_the_night("canal")
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Use the terminal"])
	await _finish_tonights_dive()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Fish at Neon Canal"])
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)

func test_the_koi_can_be_fished_from_the_nights_mooring_with_hauls_left() -> void:
	await _moor_for_the_night("canal")
	GameState.set_flag("koi_released")
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Fish at Neon Canal"])
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)
	await _press("back")
	await _wait_for_cut_to_start_and_finish()
	await runner.simulate_frames(1)
	GameState.record_catch("ghost_koi", 2.0)
	await await_idle_frame()
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Use the terminal"])

func test_a_night_dive_from_the_terminal_lands_a_record() -> void:
	await _start_new_game()
	ward.barge.position = WardPlaces.SPOTS.drain
	ward.barge.velocity = Vector3.ZERO
	GameState.start_night("drain")
	await await_idle_frame()
	await _press("rest")
	await _choose("terminal")  # The cabin's terminal row reaches the dive too (A does as well, moored)
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	# SIGNAL TRACE is the first app: picking it opens tonight's dive, ready to haul
	await _press("act")
	assert_bool(ward.terminal.app_open()).is_true()
	assert_int(ward.terminal.trace_app.screen).is_equal(TraceApp.Screen.READY)
	assert_bool(ward.terminal.trace_view.visible).is_true()
	# A fresh press starts the winch; mid-haul B doesn't leave
	await _press("act")
	assert_int(ward.terminal.trace_app.screen).is_equal(TraceApp.Screen.HAULING)
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_true()
	# The record comes up clean: the landing card shows and salvage pays
	var credits_before := GameState.credits
	var dive := GameState.night_dive
	dive.haul.outcome = HaulSim.CLEAN
	dive.haul.phase = HaulSim.DONE
	await runner.simulate_frames(2)
	assert_int(ward.terminal.trace_app.screen).is_equal(TraceApp.Screen.SURFACING)
	for frame in MAX_CUT_FRAMES:
		if ward.terminal.trace_app.screen == TraceApp.Screen.LANDED:
			break
		await runner.simulate_frames(1)
	assert_int(ward.terminal.trace_app.screen).is_equal(TraceApp.Screen.LANDED)
	assert_int(dive.landings.size()).is_equal(1)
	assert_int(GameState.credits).is_equal(credits_before + int(dive.landings[0].credits))
	assert_bool(GameState.dive_found.has("drain")).is_true()
	# Press on to the next haul, then B back to the home screen and B again out to the barge
	await _press("act")
	assert_int(ward.terminal.trace_app.screen).is_equal(TraceApp.Screen.READY)
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_false()
	await _press("back")
	for frame in MAX_CUT_FRAMES:
		if ward.mode == Ward.Mode.HINT:  # The first record opens a job: its hint card comes first
			await _press("act")
		if ward.mode == Ward.Mode.ROAM:
			break
		await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_the_relay_plays_what_is_due_and_remembers_it() -> void:
	RelayScripts.use_file("res://tests/fixtures/relay_app_scripts.json")
	await _start_new_game()
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("move_down")  # RELAY
	await _press("act")
	assert_bool(ward.terminal.relay_view.visible).is_true()
	var relay := ward.terminal.relay_app
	assert_str(relay.current_script_id()).is_equal("harbour_hello")
	# A forced call can't be put down
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_true()
	# Read on to the replies, pick the second, and read to the end of the call and the text after it
	await _press("act")
	assert_int(relay.screen).is_equal(RelayApp.Screen.REPLYING)
	await _press("move_down")
	await _press("act")
	assert_str(relay.lines[-1].text).is_equal("the ones that matter.")
	for press in 3:
		await _press("act")
	assert_int(relay.screen).is_equal(RelayApp.Screen.NOTHING_NEW)
	assert_array(GameState.relay_played).is_equal(["harbour_hello", "buoy_tide"])
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_false()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

func test_the_board_changes_words_with_the_pad_and_keeps_them() -> void:
	await _start_new_game()
	JobBook.open_job(GameState.jobs, "job_1")
	GameState.word_bank = [{"word": "MEI", "kind": "name", "source": "job1_sluice_roster"},
		{"word": "MIRA", "kind": "name", "source": "job1_ticket"}]
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("move_down")
	await _press("move_down")  # BOARD
	await _press("act")
	assert_bool(ward.terminal.board_view.visible).is_true()
	var board_app := ward.terminal.board_app
	await _press("move_right")
	await _press("move_right")
	assert_str(board_app.board.picked_word(0)).is_equal("MIRA")
	var announced := [false]
	GameState.changed.connect(func() -> void: announced[0] = true, CONNECT_ONE_SHOT)
	await _press("move_left")
	assert_bool(announced[0]).is_true()
	assert_str(board_app.board.picked_word(0)).is_equal("MEI")
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_false()
	GameState.load_from_disk()
	assert_array(GameState.jobs.job_1.picks).contains(["MEI"])

func test_records_are_read_over_the_board_without_losing_the_blank() -> void:
	await _start_new_game()
	JobBook.open_job(GameState.jobs, "job_1")
	GameState.dive_found = {"drain": {"job1_letter": [], "job1_filter_log": []}}
	ward.open_terminal("board")
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	var board_app := ward.terminal.board_app
	await _press("move_down")
	assert_int(board_app.row).is_equal(1)
	await _press("fish_log")
	assert_bool(ward.ship_log.visible).is_true()
	assert_int(ward.ship_log.get_index()).is_greater(ward.terminal_view.get_index())  # Drawn over the terminal
	assert_str(ward.ship_log.page.tab_title()).is_equal("RECORDS")
	assert_float(ward.terminal_view.modulate.v).is_less(0.5)
	var hour := GameState.hour
	await _press("move_down")
	assert_int(ward.ship_log.page.selected).is_equal(1)
	assert_float(GameState.hour).is_equal(hour)
	await _press("back")
	assert_bool(ward.ship_log.visible).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.TERMINAL)
	assert_object(ward.terminal.board_app).is_same(board_app)
	assert_that(ward.terminal_view.modulate).is_equal(Color.WHITE)
	assert_int(board_app.row).is_equal(1)
	# The log comes back to the record it was left on
	await _press("fish_log")
	assert_int(ward.ship_log.page.selected).is_equal(1)
	await _press("fish_log")
	assert_bool(ward.ship_log.visible).is_false()
	await _press("back")
	assert_bool(ward.terminal.app_open()).is_false()

func test_the_log_only_opens_over_the_board() -> void:
	await _start_new_game()
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("fish_log")
	assert_bool(ward.ship_log.visible).is_false()

func test_stepping_back_from_a_solved_board_tells_the_job_and_pays() -> void:
	await _start_new_game()
	GameState.credits = 0
	GameState.jobs = {"job_1": {"state": JobBook.SOLVED, "picks": []}}
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("back")
	for frame in MAX_CUT_FRAMES:
		if ward.mode == Ward.Mode.DIALOGUE:
			break
		await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.DIALOGUE)
	assert_int(GameState.credits).is_equal(0)  # The client has their say first
	await _finish_dialogue()
	assert_int(GameState.credits).is_equal(int(JobBook.load_job("job_1").pay))
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.TOLD)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	GameState.load_from_disk()
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.TOLD)

func test_by_day_the_signal_trace_has_no_dive() -> void:
	await _start_new_game()
	GameState.hour = 12.0
	ward.open_terminal()
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	await _press("act")
	assert_bool(ward.terminal.app_open()).is_false()
	assert_str(ward.terminal.status_label.text).contains("No dive tonight")

func test_two_boards_solved_in_one_sitting_are_both_told() -> void:
	await _start_new_game()
	GameState.jobs = {"job_3": {"state": JobBook.SOLVED, "picks": []}, "job_4": {"state": JobBook.SOLVED, "picks": []}}
	ward.tell_or_resume()
	for frame in MAX_CUT_FRAMES:
		if ward.mode != Ward.Mode.DIALOGUE:
			break
		await _press("act")
	assert_str(JobBook.state(GameState.jobs, "job_3")).is_equal(JobBook.TOLD)
	assert_str(JobBook.state(GameState.jobs, "job_4")).is_equal(JobBook.TOLD)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func _wait_for_terminal_step(wanted_step: TerminalMode.Step) -> void:
	var terminal_mode: TerminalMode = ward.mode_controllers[Ward.Mode.TERMINAL]
	for frame in MAX_CUT_FRAMES:
		if terminal_mode.step == wanted_step:
			return
		await runner.simulate_frames(1)

func test_walk_to_the_terminal_push_in_and_back_out() -> void:
	await _start_new_game()
	# Out on the water with nothing else in reach, A steps aft to the terminal
	await runner.simulate_frames(1)
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Use the terminal"])
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.TERMINAL)
	assert_bool(ward.camera_rig.hold).is_true()
	assert_bool(ward.terminal_view.visible).is_false()  # Not until the screen fills the frame
	assert_bool(ward.get_viewport().disable_3d).is_false()
	# The camera pushes in until it's square on to the screen, then the terminal takes over the screen
	await _wait_for_terminal_step(TerminalMode.Step.AT_THE_SCREEN)
	assert_bool(ward.terminal_view.visible).is_true()
	assert_bool(ward.get_viewport().disable_3d).is_true()  # Nothing of the ward shows behind it
	var screen_position: Vector3 = ward.barge.terminal_screen.global_position
	assert_float(ward.camera.global_position.distance_to(screen_position)).is_less(TerminalMode.SCREEN_DISTANCE + 0.05)
	assert_bool(ward.hud.visible).is_false()
	# The stick moves the terminal's focus, not the barge
	var barge_was_at := ward.barge.position
	await _press("move_down")
	assert_int(ward.terminal.selected).is_equal(1)
	assert_that(ward.barge.position).is_equal(barge_was_at)
	# B backs out: the screen goes, the camera pulls back, then the barge has the controls
	await _press("back")
	assert_bool(ward.terminal_view.visible).is_false()
	assert_bool(ward.get_viewport().disable_3d).is_false()
	for frame in MAX_CUT_FRAMES:
		if ward.mode == Ward.Mode.ROAM:
			break
		await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.camera_rig.hold).is_false()
	assert_float(ward.camera.global_position.distance_to(screen_position)).is_greater(2.0)

func test_at_a_fishing_spot_a_fishes_from_the_bow() -> void:
	await _start_new_game()
	GameState.hour = 12.0
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.velocity = Vector3.ZERO
	await runner.simulate_frames(1)
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Fish at Neon Canal"])
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	await runner.simulate_frames(1)
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)
	assert_str(ward.active_reel().spot).is_equal("canal")
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Hold to cast"])
	await _press("back")
	await _wait_for_cut_to_start_and_finish()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	# The cabin's row reaches the terminal from anywhere, here at a spot
	await _press("rest")
	await _choose("terminal")
	assert_int(ward.mode).is_equal(Ward.Mode.TERMINAL)

func test_a_press_too_many_after_a_dialogue_stays_out_of_the_terminal() -> void:
	await _start_new_game()
	ward.play_dialogue([{"who": Story.RUI, "text": "Oi."}], ward._resume_free)
	while ward.mode == Ward.Mode.DIALOGUE:
		await _press("act")
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	await runner.simulate_frames(ceili(RoamMode.AFTER_TALK * 60.0) + 2)
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.TERMINAL)

func test_under_way_a_offers_nothing_rather_than_the_terminal() -> void:
	await _start_new_game()
	ward.barge.velocity = Vector3(0, 0, -5.0)
	runner.simulate_action_press("move_up")  # Keep the throttle open so the barge stays under way
	await runner.simulate_frames(2)
	assert_bool(ward.hud.prompt_bar.prompts.any(func(prompt: Array) -> bool: return prompt[1] == "Use the terminal")).is_false()
	runner.simulate_action_press("act")
	await runner.simulate_frames(2)
	runner.simulate_action_release("act")
	runner.simulate_action_release("move_up")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)

func test_the_barge_carries_the_terminal_screen() -> void:
	var screen_material: ShaderMaterial = ward.barge.terminal_screen.material_override
	assert_object(screen_material.get_shader_parameter("screen_texture")).is_same(ward.terminal.get_texture())



func test_settings_change_at_once_and_are_kept_for_next_time() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	assert_array(_option_ids()).is_equal(["music", "effects", "ambience", "voice", "back"])
	# Music steps round from full to off, keeping its row
	await _choose("music")
	assert_int(ward.settings.music).is_equal(0)
	assert_float(Ambience.music_volume_db).is_less_equal(-60.0)
	assert_str(_menu_heading()).is_equal("SETTINGS")
	assert_int(ward.menu.selected).is_equal(0)
	# Sound effects turn the Sfx bus down
	await _choose("effects")
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Audio.SFX_BUS))).is_less_equal(-60.0)
	# Ambience turns the rain down, and it stays down under a roof and back out again
	await _choose("ambience")
	await runner.simulate_frames(60)
	assert_float(Ambience.loudest_rain_db()).is_less_equal(-60.0)
	Ambience.set_indoors(true)
	Ambience.set_indoors(false)
	await runner.simulate_frames(60)
	assert_float(Ambience.loudest_rain_db()).is_less_equal(-60.0)
	assert_float(Ambience.hum_player.volume_db).is_less_equal(-60.0)
	# Quality can force the Deck preset, live
	await _settings_tab("DISPLAY")
	await _choose("quality")
	assert_str(ward.settings.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_bool(ward.uses_deck_preset()).is_true()
	# The retro filter and the terminal's CRT
	await _choose("retro")
	assert_bool(ward.retro_filter).is_true()
	await _choose("crt")
	assert_float(ward.terminal_view.crt_material.get_shader_parameter("scan_alpha")).is_equal(GameSettings.CRT_SCAN_ALPHAS[2])
	# Rumble steps from normal to strong
	await _settings_tab("CONTROLS")
	await _choose("rumble")
	assert_int(Haptics.strength).is_equal(3)
	await _choose("reel_toggle")
	await _settings_tab("ACCESSIBILITY")
	await _choose("text_size")
	assert_float(UiKit.text_scale).is_equal(1.15)
	await _choose("text_speed")
	assert_float(ward.dialogue.chars_per_second).is_greater(52.0)
	await _choose("screen_effects")
	assert_int(ward.fx.effects).is_equal(GameSettings.EFFECTS_REDUCED)
	await _choose("easy_reel")
	assert_bool(ReelApp.easy_reel).is_true()
	await _choose("brisk_walk")
	assert_bool(ward.walker.brisk).is_true()
	# All of it is saved for next time
	var saved := GameSettings.load_from(Ward.settings_path)
	assert_int(saved.ambience).is_equal(0)
	assert_int(saved.music).is_equal(0)
	assert_int(saved.effects).is_equal(0)
	assert_str(saved.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_bool(saved.retro_filter).is_true()
	assert_int(saved.crt).is_equal(2)
	assert_int(saved.rumble).is_equal(3)
	assert_bool(saved.easy_reel).is_true()
	assert_bool(saved.brisk_walk).is_true()
	assert_bool(saved.reel_toggle).is_true()
	assert_int(saved.text_size).is_equal(1)
	assert_int(saved.screen_effects).is_equal(GameSettings.EFFECTS_REDUCED)

func _settings_tab(group: String) -> void:
	for step in SettingsMenu.Group.size():
		if ward.menu.sub_label.text.contains("[%s]" % group):
			return
		await _press("move_right")


func test_the_settings_menu_fits_a_deck_screen_whichever_row_is_picked() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	# The menu is centred on screen; it fits if it's no taller than the screen, with a little room
	for group in SettingsMenu.Group.size():
		for row in ward.menu.options.size():
			ward.menu.select(row)
			await runner.simulate_frames(5)
			assert_float(ward.menu.get_combined_minimum_size().y).override_failure_message("row %s" % ward.menu.options[row].id).is_less_equal(780.0)
		await _press("move_right")

func test_settings_come_in_four_tabs_that_hold_every_setting() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	var seen := []
	for group in SettingsMenu.Group.size():
		assert_str(ward.menu.sub_label.text).contains("[%s]" % SettingsMenu.GROUP_NAMES[group])
		for option: Dictionary in ward.menu.options:
			seen.append(option.id)
		await _press("move_right")
	assert_str(ward.menu.sub_label.text).contains("[SOUND]")
	for id: String in ["music", "voice", "quality", "frame_cap", "ink_on_people", "crt", "rumble", "reel_toggle", "invert_y", "text_size", "screen_effects",
			"text_speed", "easy_reel", "brisk_walk", "spot_outlines"]:
		assert_array(seen).contains([id])


# --- How the menus read ---

const EXIT_ROW_IDS := ["back", "leave", "close"]

# Every menu's rows and descriptions read cleanly: no double space where two sentences were joined, and the row
# that leaves a menu is always called Back
func test_every_menu_reads_cleanly_and_leaves_by_back() -> void:
	await _start_new_game()
	GameState.credits = 30  # Some rows a few credits short, which adds to their descriptions
	GameState.record_catch("chrome_carp", 1.2)
	GameState.cooler.append({"id": "chrome_carp", "weight": 1.2})
	for menu: ZoneMenu in [RuiMenu.new(ward), HexMenu.new(ward), CabinMenu.new(ward), GiftMenu.new(ward, "rui"),
			BaitMenu.new(ward), PauseMenu.new(ward), ShopMenu.new(ward, "rui"), ShopMenu.new(ward, "hex"), ShopMenu.new(ward, "catalogue")]:
		ward.open_menu(menu)
		var heading := _menu_heading()
		for option: Dictionary in ward.menu.options:
			var text: String = option.text
			var desc: String = option.get("desc", "")
			assert_bool(text.contains("  ") or desc.contains("  ")) \
				.override_failure_message("%s / %s: a double space in '%s' / '%s'" % [heading, option.id, text, desc]).is_false()
			if option.id in EXIT_ROW_IDS:
				assert_str(text).override_failure_message("%s: the way out is '%s'" % [heading, text]).is_equal("Back")

func test_a_first_time_hint_is_a_card_that_holds_the_world_until_dismissed() -> void:
	await _start_new_game()
	ward.barge.position = WardPlaces.SPOTS.canal
	await ward.start_night("canal")
	assert_int(ward.mode).is_equal(Ward.Mode.HINT)
	assert_bool(ward.hint_card.visible).is_true()
	var hour := GameState.hour
	await runner.simulate_frames(30)
	assert_float(GameState.hour).is_equal(hour)
	await _press("act")
	assert_bool(ward.hint_card.visible).is_false()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.terminal_view.visible).is_false()  # The press closed the card and did nothing else

func test_a_button_can_be_moved_from_the_controls_page_and_is_kept() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	await _settings_tab("CONTROLS")
	await _choose("remap")
	assert_str(_menu_heading()).is_equal("CONTROLS")
	await _choose("rest")
	assert_str(ward.remap_capture.action).is_equal("rest")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_T
	press.pressed = true
	Input.parse_input_event(press)
	await runner.simulate_frames(3)
	press.pressed = false
	Input.parse_input_event(press)
	await runner.simulate_frames(3)
	assert_str(ward.remap_capture.action).is_equal("")
	assert_int(InputRemap.key("rest")).is_equal(KEY_T)
	assert_str(_menu_heading()).is_equal("CONTROLS")
	assert_dict(GameSettings.load_from(Ward.settings_path).bindings).contains_keys(["rest"])
	await _choose("reset")
	assert_int(InputRemap.key("rest")).is_equal(KEY_R)
	await _press("back")
	assert_str(_menu_heading()).is_equal("SETTINGS")
