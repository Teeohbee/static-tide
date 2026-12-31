extends GameSuite
# Home driven the way a player drives it, by pressing actions and picking rows: the title, the menus, settings, sleep and
# the blinks between. The quit rows aren't covered: picking one ends the test run.

const MAX_CUT_FRAMES := 600

var runner: GdUnitSceneRunner
var home: Home

func before_test() -> void:
	super()
	runner = scene_runner(Home.SCENE)
	home = runner.scene()

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _wait_for_cut() -> void:
	for frame in MAX_CUT_FRAMES:
		if not home.fx.is_busy():
			break
		await runner.simulate_frames(1)

# A cut that is about to start isn't busy on its first frame
func _wait_for_cut_to_start_and_finish() -> void:
	for frame in 30:
		if home.fx.is_busy():
			break
		await runner.simulate_frames(1)
	await _wait_for_cut()

func _start_new_game() -> void:
	await _press("act")  # Press start
	await _press("act")  # New game, the first row with no save
	await _wait_for_cut_to_start_and_finish()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

func _menu_heading() -> String:
	return home.menu.title_label.text if home.menu.is_open() else ""

func _option_ids() -> Array:
	return home.menu.options.map(func(option: Dictionary) -> String: return option.id)

func _option(id: String) -> Dictionary:
	for option: Dictionary in home.menu.options:
		if option.id == id:
			return option
	return {}

func _choose(id: String) -> void:
	var index := _option_ids().find(id)
	assert_int(index).override_failure_message("no row '%s' in %s %s" % [id, _menu_heading(), _option_ids()]).is_not_equal(-1)
	home.menu.select(index)
	await _press("act")

func _finish_dialogue() -> void:
	while home.mode == Zone.Mode.DIALOGUE:
		home.dialogue.text_label.visible_characters = -1
		home.dialogue.advance()
	await runner.simulate_frames(1)

# --- The title ---

func _title_rows() -> Array:
	return home.title.options.map(func(option: Dictionary) -> String: return option.id)

func test_the_title_starts_a_new_game_and_continues_a_saved_one() -> void:
	assert_int(home.mode).is_equal(Zone.Mode.TITLE)
	assert_bool(home.title.visible).is_true()
	assert_bool(home.hud.visible).is_false()
	assert_array(_title_rows()).is_equal(["new", "quit"])
	await _start_new_game()
	assert_bool(home.title.visible).is_false()
	assert_bool(home.hud.visible).is_true()
	assert_int(GameState.day).is_equal(1)
	assert_vector(home.walker.position).is_equal(RooftopPlan.STARTS_AT)
	# Walk off, earn something, then save and go to the title from the pause menu
	home.walker.place(home.walk_map, Vector3(0.6, RooftopPlan.DECK_Y, 5.6), 0.0)
	GameState.credits = 77
	await _press("pause")
	await _choose("title")
	await _wait_for_cut_to_start_and_finish()
	assert_int(home.mode).is_equal(Zone.Mode.TITLE)
	assert_vector(home.walker.position).is_equal(RooftopPlan.STARTS_AT)
	assert_array(_title_rows()).is_equal(["continue", "new", "quit"])
	# Continue loads the save
	GameState.credits = 0
	await _press("act")
	await _press("act")
	await _wait_for_cut_to_start_and_finish()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_int(GameState.credits).is_equal(77)

func test_an_old_save_offers_a_new_game_and_keeps_a_copy() -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "credits": 5, "day": 9}))
	file.close()
	GameState.load_from_disk()
	home.go_to_title()
	assert_array(_title_rows()).is_equal(["new", "quit"])
	assert_str(home.title.note).is_equal(Zone.OLD_SAVE_NOTE)
	await _start_new_game()
	var backup := GameState.old_save_path()
	assert_bool(FileAccess.file_exists(backup)).is_true()
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(backup)).day)).is_equal(9)
	assert_int(GameState.day).is_equal(1)
	# Back at the title, the new save continues and the note has gone
	home.go_to_title()
	assert_array(_title_rows()).is_equal(["continue", "new", "quit"])
	assert_str(home.title.note).is_empty()
	DirAccess.remove_absolute(backup)

func _choose_on_title(id: String) -> void:
	var ids: Array = _title_rows()
	assert_int(ids.find(id)).override_failure_message("no title row '%s' in %s" % [id, ids]).is_not_equal(-1)
	home.title.selected = ids.find(id)
	await _press("act")

func _save_on_disk() -> String:
	return FileAccess.get_file_as_string(GameState.save_file_path)

func test_new_game_over_a_save_asks_first_and_never_mind_keeps_it() -> void:
	GameState.credits = 250
	GameState.day = 6
	GameState.save()
	GameState.load_from_disk()
	home.go_to_title()
	var previous_save := _save_on_disk()
	await _press("act")  # Press start
	await _choose_on_title("new")
	assert_int(home.mode).is_equal(Zone.Mode.TITLE)
	assert_str(home.title.note).is_equal(Zone.START_OVER_NOTE)
	assert_array(_title_rows()).is_equal(["never_mind", "start_over"])
	assert_int(home.title.selected).is_equal(0)  # The safe row is the one under the thumb
	await _press("act")  # Never mind
	assert_array(_title_rows()).is_equal(["continue", "new", "quit"])
	assert_str(home.title.note).is_empty()
	assert_str(_save_on_disk()).is_equal(previous_save)
	assert_int(GameState.day).is_equal(6)

func test_back_on_the_start_over_question_is_never_mind() -> void:
	GameState.save()
	GameState.load_from_disk()
	home.go_to_title()
	await _press("act")
	await _choose_on_title("new")
	await _press("back")
	assert_array(_title_rows()).is_equal(["continue", "new", "quit"])

func test_starting_over_resets_and_keeps_the_old_save_aside() -> void:
	GameState.credits = 250
	GameState.day = 6
	GameState.save()
	GameState.load_from_disk()
	home.go_to_title()
	await _press("act")
	await _choose_on_title("new")
	await _choose_on_title("start_over")
	await _wait_for_cut_to_start_and_finish()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_int(GameState.day).is_equal(1)
	assert_int(GameState.credits).is_equal(0)
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.previous_save_path()))
	assert_int(int(kept.day)).is_equal(6)

# --- Blinks ---

func test_a_blink_swells_and_is_over_in_a_quarter_second() -> void:
	await _start_new_game()
	Audio.clear_cue_history()
	home.blink_to(func() -> void: pass)
	assert_array(Audio.cue_history).contains(["swell"])
	for frame in 30:
		if home.fx.is_busy():
			break
		await runner.simulate_frames(1)
	assert_bool(home.fx.is_busy()).is_true()
	var frames := 0
	while home.fx.is_busy() and frames < 120:
		await runner.simulate_frames(1)
		frames += 1
	assert_int(frames).is_less_equal(int(ScreenFx.BLINK_SECONDS * 60) + 4)

func test_a_press_during_a_transition_arrives_after_it() -> void:
	await _start_new_game()
	home.blink_to(func() -> void: pass)
	for frame in 30:
		if home.fx.past_cover():
			break
		await runner.simulate_frames(1)
	assert_bool(home.fx.past_cover()).is_true()
	runner.simulate_action_press("pause")
	await runner.simulate_frames(1)
	runner.simulate_action_release("pause")
	assert_bool(home.fx.is_busy()).is_true()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	await _wait_for_cut()
	await runner.simulate_frames(2)
	assert_str(_menu_heading()).is_equal("PAUSED")

# --- The pause menu ---

func test_the_pause_menu_rows_and_where_each_one_goes() -> void:
	await _start_new_game()
	await _press("pause")
	assert_int(home.mode).is_equal(Zone.Mode.MENU)
	assert_str(_menu_heading()).is_equal("PAUSED")
	assert_array(_option_ids()).is_equal(["resume", "settings", "title", "quit"])
	assert_bool(home.dim.visible).is_true()
	assert_bool(home.hud.visible).is_true()
	await _choose("resume")
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_bool(home.menu.is_open()).is_false()
	assert_bool(home.dim.visible).is_false()
	# Settings opens its own menu, and back returns to the pause menu on the settings row
	await _press("pause")
	await _choose("settings")
	assert_str(_menu_heading()).is_equal("SETTINGS")
	await _press("back")
	assert_str(_menu_heading()).is_equal("PAUSED")
	assert_int(home.menu.selected).is_equal(ZoneMenu.row_of("settings", home.menu.options))

func test_back_and_pause_both_close_the_pause_menu() -> void:
	await _start_new_game()
	await _press("pause")
	await _press("back")
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_bool(home.menu.is_open()).is_false()
	await _press("pause")
	await _press("pause")
	assert_int(home.mode).is_equal(Zone.Mode.WALK)

# --- Sleep ---

func _go_to_bed() -> void:
	home.open_menu(home.cabin_menu())
	await runner.simulate_frames(1)
	await _choose("rest")

func test_sleeping_turns_the_day_over_and_saves() -> void:
	await _start_new_game()
	assert_float(GameState.hour).is_greater_equal(18.0)
	await _go_to_bed()
	assert_bool(home.menu.is_open()).is_false()
	await _wait_for_cut_to_start_and_finish()
	assert_int(GameState.day).is_equal(2)
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	GameState.day = 0
	GameState.load_from_disk()
	assert_int(GameState.day).is_equal(2)

func test_falling_asleep_dims_the_cabin_lamp_and_wakes_on_the_cabin() -> void:
	await _start_new_game()
	var lamp: float = home.barge.cabin_lamp.light_energy
	await _go_to_bed()
	await runner.simulate_frames(50)
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.REST)
	assert_float(home.barge.cabin_lamp.light_energy).is_less(lamp * 0.7)
	assert_bool(Ambience.indoors).is_true()  # The rain on the roof
	await _wait_for_cut()
	assert_int(GameState.day).is_equal(2)
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.REST)
	assert_float(home.barge.cabin_lamp.light_energy).is_equal_approx(lerpf(1.6, 0.9, home._daylight), 0.001)
	assert_bool(Ambience.indoors).is_false()
	await runner.simulate_frames(int(Zone.REST_WAKE_SECONDS * 60) + 2)
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.WALK)

func test_moving_off_ends_the_waking_shot() -> void:
	await _start_new_game()
	await _go_to_bed()
	await _wait_for_cut_to_start_and_finish()
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.REST)
	runner.simulate_action_press("move_up")
	await runner.simulate_frames(2)
	runner.simulate_action_release("move_up")
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.WALK)

# --- Hex ---

func test_hexs_menu_is_away_while_she_talks_and_back_after() -> void:
	await _start_new_game()
	home.talk_to("hex")
	assert_int(home.mode).is_equal(Zone.Mode.DIALOGUE)
	assert_bool(home.menu.is_open()).is_false()
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")
	GameState.treasures["neon_cat"] = Treasures.ABOARD
	home.open_menu(home.local_menu("hex"))
	await _choose("mend:neon_cat")
	assert_int(home.mode).is_equal(Zone.Mode.DIALOGUE)
	assert_bool(home.menu.is_open()).is_false()
	await _finish_dialogue()
	assert_str(_menu_heading()).is_equal("HEX // REPAIR")

# The HUD's credits count up or down to a new total; under a shop menu, which shows its own, they match it at once
func test_the_hud_credits_match_a_shop_menu_at_once() -> void:
	await _start_new_game()
	GameState.credits = 648
	await runner.simulate_frames(1)
	home.open_menu(ShopMenu.new(home, "hex"))
	await runner.simulate_frames(1)
	assert_int(home.hud.shown_credits()).is_equal(648)
	GameState.credits = 640  # Something bought
	await runner.simulate_frames(1)
	assert_int(home.hud.shown_credits()).is_equal(640)

# --- Settings ---

func test_settings_change_at_once_and_are_kept_for_next_time() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	assert_array(_option_ids()).is_equal(["music", "effects", "ambience", "voice", "back"])
	# Music steps round from full to off, keeping its row
	await _choose("music")
	assert_int(home.settings.music).is_equal(0)
	assert_float(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Music.BUS))).is_less_equal(-60.0)
	assert_str(_menu_heading()).is_equal("SETTINGS")
	assert_int(home.menu.selected).is_equal(0)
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
	assert_str(home.settings.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_bool(home.uses_deck_preset()).is_true()
	# Rumble steps from normal to strong
	await _settings_tab("CONTROLS")
	await _choose("rumble")
	assert_int(Haptics.strength).is_equal(3)
	await _choose("winch_toggle")
	await _settings_tab("ACCESSIBILITY")
	await _choose("text_size")
	assert_float(UiKit.text_scale).is_equal(1.15)
	await _choose("text_speed")
	assert_float(home.dialogue.chars_per_second).is_greater(52.0)
	await _choose("screen_effects")
	assert_int(home.fx.effects).is_equal(GameSettings.EFFECTS_REDUCED)
	await _choose("brisk_walk")
	assert_bool(home.walker.brisk).is_true()
	# All of it is saved for next time
	var saved := GameSettings.load_from(Zone.settings_path)
	assert_int(saved.ambience).is_equal(0)
	assert_int(saved.music).is_equal(0)
	assert_int(saved.effects).is_equal(0)
	assert_str(saved.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_int(saved.rumble).is_equal(3)
	assert_bool(saved.brisk_walk).is_true()
	assert_bool(saved.winch_toggle).is_true()
	assert_int(saved.text_size).is_equal(1)
	assert_int(saved.screen_effects).is_equal(GameSettings.EFFECTS_REDUCED)

func _settings_tab(group: String) -> void:
	for step in SettingsMenu.Group.size():
		if home.menu.sub_label.text.contains("[%s]" % group):
			return
		await _press("move_right")

func test_the_settings_menu_fits_a_deck_screen_whichever_row_is_picked() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	# The menu is centred on screen; it fits if it's no taller than the screen, with a little room
	for group in SettingsMenu.Group.size():
		for row in home.menu.options.size():
			home.menu.select(row)
			await runner.simulate_frames(5)
			assert_float(home.menu.get_combined_minimum_size().y).override_failure_message("row %s" % home.menu.options[row].id).is_less_equal(780.0)
		await _press("move_right")

func test_settings_come_in_four_tabs_that_hold_every_setting() -> void:
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	var seen := []
	for group in SettingsMenu.Group.size():
		assert_str(home.menu.sub_label.text).contains("[%s]" % SettingsMenu.GROUP_NAMES[group])
		for option: Dictionary in home.menu.options:
			seen.append(option.id)
		await _press("move_right")
	assert_str(home.menu.sub_label.text).contains("[SOUND]")
	for id: String in ["music", "voice", "quality", "frame_cap", "ink_on_people", "rumble", "winch_toggle", "invert_y", "text_size", "screen_effects",
			"text_speed", "brisk_walk"]:
		assert_array(seen).contains([id])

func test_a_button_can_be_moved_from_the_controls_page_and_is_kept() -> void:
	var usual := InputRemap.key("first_person")
	await _start_new_game()
	await _press("pause")
	await _choose("settings")
	await _settings_tab("CONTROLS")
	await _choose("remap")
	assert_str(_menu_heading()).is_equal("CONTROLS")
	await _choose("first_person")
	assert_str(home.remap_capture.action).is_equal("first_person")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_T
	press.pressed = true
	Input.parse_input_event(press)
	await runner.simulate_frames(3)
	press.pressed = false
	Input.parse_input_event(press)
	await runner.simulate_frames(3)
	assert_str(home.remap_capture.action).is_equal("")
	assert_int(InputRemap.key("first_person")).is_equal(KEY_T)
	assert_str(_menu_heading()).is_equal("CONTROLS")
	assert_dict(GameSettings.load_from(Zone.settings_path).bindings).contains_keys(["first_person"])
	await _choose("reset")
	assert_int(InputRemap.key("first_person")).is_equal(usual)
	await _press("back")
	assert_str(_menu_heading()).is_equal("SETTINGS")

# --- How the menus read ---

const EXIT_ROW_IDS := ["back", "leave", "close"]

# No double space where two sentences were joined, and the row that leaves is always called Back
func test_every_menu_reads_cleanly_and_leaves_by_back() -> void:
	await _start_new_game()
	GameState.credits = 30  # Some rows a few credits short, which adds to their descriptions
	GameState.haul = [{"name": SalvageThing.records()[0].name, "worth": 20, "fetched": 10, "condition": 0.5}]
	GameState.treasures["neon_cat"] = Treasures.ABOARD
	for menu: ZoneMenu in [home.local_menu("hex"), home.cabin_menu(), PauseMenu.new(home), SettingsMenu.new(home), RemapMenu.new(home),
			ShopMenu.new(home, "hex"), HomeKioskMenu.new(home)]:
		home.open_menu(menu)
		var heading := _menu_heading()
		for option: Dictionary in home.menu.options:
			var text: String = option.text
			var desc: String = option.get("desc", "")
			assert_bool(text.contains("  ") or desc.contains("  ")) \
				.override_failure_message("%s / %s: a double space in '%s' / '%s'" % [heading, option.id, text, desc]).is_false()
			if option.id in EXIT_ROW_IDS:
				assert_str(text).override_failure_message("%s: the way out is '%s'" % [heading, text]).is_equal("Back")
