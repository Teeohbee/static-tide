extends GameSuite
# A night's hauling joined to Home: out on the tug, back with finds in the morning or empty-handed at dusk

const PRESSES: Array[String] = ["act", "back", "pause", "throttle", "move_down", "move_right"]

var place: Node

func before_test() -> void:
	super()
	place = auto_free(Node.new())
	add_child(place)

func after_test() -> void:
	Zone.back_from_sea = Zone.Back.TITLE
	for action: String in PRESSES:
		Input.action_release(action)
	super()

func _home() -> Home:
	var home: Home = (load(Home.SCENE) as PackedScene).instantiate()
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
	Ambience.thunder._rumbles.append([60.0, 3000.0, 0.0])
	out._tie_up()
	GameState.load_from_disk()
	assert_int(GameState.haul_value()).is_equal(20)
	assert_int(GameState.day).is_equal(day + 1)
	assert_bool(await _until(func() -> bool: return _only_child() is Home)).is_true()
	assert_array(Ambience.thunder._rumbles).is_empty()
	var home := _only_child() as Home
	assert_int(home.mode).is_not_equal(Zone.Mode.TITLE)
	assert_int(home.haul_on_deck.get_child_count()).is_equal(1)
	assert_bool(await _until(func() -> bool: return "Hex buys salvage." in home.hud.toast_text)).is_true()
	assert_int(GameState.credits).is_equal(credits)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)

func test_coming_home_says_only_what_you_havent_been_told() -> void:
	var home := _home()
	home._start_game(true)
	GameState.haul = [{"name": "Tin trunk", "condition": 1.0, "worth": 20, "fetched": 20}]
	home._say_on_waking("morning")
	assert_str(home.hud.toast_text).contains("Hex buys salvage.")
	GameState.load_from_disk()
	home.hud.toast("")
	home._say_on_waking("morning")
	assert_str(home.hud.toast_text).is_empty()
	GameState.haul = [{"name": "Tin trunk", "condition": 1.0, "worth": 20, "fetched": 20}]
	GameState.treasures[Treasures.ids(Treasures.SIGN)[0]] = Treasures.ABOARD
	home._say_on_waking("morning")
	assert_str(home.hud.toast_text).contains("mend that sign").not_contains("Hex buys salvage.")

func test_you_can_head_home_from_the_buoy_at_full_speed() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	out.night.sail_to(Vector2(-60, 0))
	out.barge.position = Vector3(5, 0, 0)
	out.barge.velocity = out.barge.forward() * 6.0
	out._offer()
	assert_array(out.hud.prompts.prompts).contains([["A", "Head home"]])
	Input.action_press("act")
	assert_bool(await _until(func() -> bool: return out.leaving, 2.0)).is_true()
	assert_int(out.night.stage).is_equal(HaulNight.Stage.HOME)

func test_youre_told_to_stop_over_a_find_only_until_youve_done_it() -> void:
	const TOLD := "Something's below. Ease off and stop."
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = out.barge.forward() * 6.0
	out._offer()
	assert_str(out.hud.advice.text).is_equal(TOLD)
	out._go_to_the_console()
	out.night.leave()
	out._leave_the_console()
	out.hud.say("")
	out._offer()
	assert_str(out.hud.advice.text).is_empty()

func test_later_nights_dont_say_to_stop_over_a_find() -> void:
	GameState.set_flag(GameState.HAS_HAULED)
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.velocity = out.barge.forward() * 6.0
	out.hud.say("")
	out._offer()
	assert_str(out.hud.advice.text).is_empty()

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
	out.open_menu(out.pause_menu())
	out.current_menu.choose("give_up")
	assert_bool(await _until(func() -> bool: return _only_child() is Home)).is_true()
	assert_int((_only_child() as Home).mode).is_equal(Zone.Mode.WALK)
	assert_int(GameState.day).is_equal(day)
	assert_int(GameState.credits).is_equal(credits)
	assert_array(GameState.haul).is_empty()
	assert_dict(GameState.treasures).is_empty()
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)

func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame
	await get_tree().process_frame

func _pick(out: NightOut, id: String) -> void:
	for row in out.menu.options.size():
		if out.menu.options[out.menu.selected].id == id:
			break
		await _tap("move_down")
	assert_str(out.menu.options[out.menu.selected].id).is_equal(id)
	await _tap("act")

func _open_settings(out: NightOut, group: SettingsMenu.Group) -> void:
	await _until(func() -> bool: return not out.fx.is_busy())
	await _tap("pause")
	await _pick(out, "settings")
	for step in group:
		await _tap("move_right")

func test_settings_can_be_changed_at_sea_and_take_effect_at_once() -> void:
	var out := _night_out()
	await _open_settings(out, SettingsMenu.Group.DISPLAY)
	await _pick(out, "quality")
	assert_bool(out.look.light_touch).is_true()
	await _tap("move_right")
	await _pick(out, "rumble")
	assert_int(Haptics.strength).is_equal(GameSettings.RUMBLE_NORMAL + 1)
	await _tap("move_right")
	var advice := out.hud.advice.get_theme_font_size("font_size")
	await _pick(out, "text_size")
	assert_int(out.hud.advice.get_theme_font_size("font_size")).is_greater(advice)
	assert_float(out.look.surface.get_shader_parameter("flicker")).is_equal(1.0)
	assert_str(FileAccess.get_file_as_string("res://world_v2/look/ward_surface.gdshaderinc")).contains("uniform float flicker =")
	await _pick(out, "screen_effects")
	assert_float(out.rig.steadiness).is_equal(NightOut.STEADINESS[GameSettings.EFFECTS_REDUCED])
	assert_float(out.look.surface.get_shader_parameter("flicker")).is_equal(0.0)
	var saved := GameSettings.load_from(Zone.settings_path)
	assert_str(saved.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_int(saved.text_size).is_equal(1)

func test_backing_out_of_the_settings_at_sea_goes_to_the_pause_menu_then_the_water() -> void:
	var out := _night_out()
	await _open_settings(out, SettingsMenu.Group.CONTROLS)
	await _pick(out, "remap")
	for row: String in ["remap", "settings"]:
		await _tap("back")
		assert_str(out.menu.options[out.menu.selected].id).is_equal(row)
	await _tap("back")
	assert_bool(out.menu.is_open()).is_false()
	assert_int(out.night.stage).is_equal(HaulNight.Stage.SAILING)

func test_a_button_can_be_changed_at_sea() -> void:
	var out := _night_out()
	await _open_settings(out, SettingsMenu.Group.CONTROLS)
	await _pick(out, "remap")
	await _pick(out, "next_target")
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_RIGHT_STICK
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(InputRemap.pad_button("next_target")).is_equal(JOY_BUTTON_RIGHT_STICK)
	press.pressed = false
	Input.parse_input_event(press)

func test_settings_at_sea_leave_out_what_only_shows_at_home() -> void:
	var out := _night_out()
	var offered := []
	for group in SettingsMenu.Group.size():
		var settings := SettingsMenu.new(out)
		settings.group = group as SettingsMenu.Group
		out.open_menu(settings)
		offered.append_array(out.menu.options.map(func(row: Dictionary) -> String: return row.id))
	assert_array(offered).contains(["music", "quality", "rumble", "winch_toggle", "invert_y", "text_size", "screen_effects"])
	for id: String in NightOut.ONLY_AT_HOME:
		assert_array(offered).not_contains([id])

func _at_the_winch(toggle: bool) -> NightOut:
	var out := _night_out()
	out.settings.winch_toggle = toggle
	await _until(func() -> bool: return not out.fx.is_busy())
	_stop_over_something(out)
	await get_tree().process_frame
	return out

func _stop_over_something(out: NightOut) -> void:
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out._go_to_the_console()
	out.drop.skip()

func _frames(count: int) -> void:
	for frame in count:
		await get_tree().process_frame

func test_the_winch_lifts_only_while_a_is_held() -> void:
	var out := await _at_the_winch(false)
	assert_array(out.hud.prompts.prompts).contains([["A", "Hold to lift"]])
	Input.action_press("act")
	await _frames(20)
	assert_float(out.night.current.haul.motor).is_greater(0.3)
	Input.action_release("act")
	await _frames(40)
	assert_float(out.night.current.haul.motor).is_less(0.05)

func test_on_toggle_a_press_starts_the_winch_and_the_next_stops_it() -> void:
	var out := await _at_the_winch(true)
	assert_array(out.hud.prompts.prompts).contains([["A", "Start the winch"]])
	await _tap("act")
	await _frames(20)
	assert_float(out.night.current.haul.motor).is_greater(0.3)
	assert_array(out.hud.prompts.prompts).contains([["A", "Stop the winch"]])
	await _tap("act")
	await _frames(40)
	assert_float(out.night.current.haul.motor).is_less(0.05)

func test_on_toggle_a_load_set_down_waits_for_another_press() -> void:
	var out := await _at_the_winch(true)
	await _tap("act")
	var haul := out.night.current.haul
	haul.stuck = 0.0
	haul.lift = 0.01
	haul.speed = -4.0
	haul._safe = SteerHaul.BUMP_SAFE
	await _frames(30)
	assert_bool(haul.hooked).is_false()

func test_on_toggle_the_winch_is_as_you_left_it_after_a_pause() -> void:
	var out := await _at_the_winch(true)
	await _tap("act")
	await _tap("pause")
	await _tap("back")
	await _frames(20)
	assert_float(out.night.current.haul.motor).is_greater(0.3)

func test_on_toggle_the_next_lift_starts_with_the_winch_off() -> void:
	var out := await _at_the_winch(true)
	await _tap("act")
	out._surface(out.night.current.haul)
	out._stow()
	_stop_over_something(out)
	await _frames(10)
	assert_bool(out.night.current.haul.hooked).is_false()

func test_the_sea_gets_up_with_the_weather() -> void:
	var swells := ["clear", "fog", "sunset", "drizzle", "downpour", "storm"].map(NightOut.swell_in)
	assert_float(swells[0]).is_equal(0.0)
	assert_float(swells[3]).is_equal(NightSea.LIGHT)
	assert_float(swells[5]).is_equal(1.0)
	for i in 5:
		assert_float(swells[i]).is_less(swells[i + 1])
	var out := _night_out()
	for weather: String in Calendar.WEATHERS:
		out.cast_off(weather)
		assert_float(out.sea.swell).override_failure_message(weather).is_equal(NightSea.SWELLS[weather])

func test_a_storm_night_has_gusts_and_the_shader_is_told_which_way_they_go() -> void:
	var out := _night_out()
	out.cast_off("storm")
	var gusts := out.sea.gusts
	for second in 60:
		if gusts.strength <= 0.0:
			gusts.step(Vector2(-300, 90), Vector2.LEFT, true, 0.5)
	assert_float(gusts.strength).is_greater(0.0)
	var numbers := out.look.sea_numbers()
	assert_float(numbers[14]).is_equal_approx(gusts.strength, 0.001)
	assert_array(Array(numbers.slice(16))).is_equal(Array(PackedFloat32Array([gusts.middle.x, gusts.middle.y, gusts.way.x, gusts.way.y])))

func test_gusts_leave_the_still_water_over_a_find_alone() -> void:
	var out := _night_out()
	var gusts := out.sea.gusts
	gusts.strength = 1.0
	for lying in out.night.lying:
		gusts.middle = lying.at
		assert_float(gusts.felt(lying.at)).is_zero()

func test_it_blows_only_while_shes_sailing_and_nothing_holds_the_game() -> void:
	var out := _night_out()
	await _until(func() -> bool: return not out.fx.is_busy())
	assert_bool(_blows(out)).is_true()
	out.open_menu(SettingsMenu.new(out))
	assert_bool(_blows(out)).is_false()
	out.menu.close()
	assert_bool(_blows(out)).is_true()
	out.leaving = true
	assert_bool(_blows(out)).is_false()
	out.leaving = false
	_stop_over_something(out)
	assert_bool(_blows(out)).is_false()

func _blows(out: NightOut) -> bool:
	out.sea.gusts.cast_off("storm")
	for frame in 40:
		out.sea.gusts._next_in = minf(out.sea.gusts._next_in, 0.0)
		out._process(0.01)
	return out.sea.gusts.strength > 0.0

func test_a_night_has_its_days_weather() -> void:
	while GameState.weather() != "storm":
		GameState.day += 1
	var out := _night_out()
	assert_float(out.sea.swell).is_equal(1.0)
	assert_float(out.look.rain).is_equal(1.0)
	assert_bool(Ambience.storming).is_true()

func test_rain_ashore_is_rain_at_sea_and_any_other_night_is_amber() -> void:
	var out := _night_out()
	for weather: String in Calendar.WEATHERS:
		out.cast_off(weather)
		var is_wet := weather in ["drizzle", "downpour", "storm"]
		assert_float(out.look.rain).override_failure_message(weather).is_equal(Calendar.RAIN[weather] if is_wet else 0.0)
		assert_float(Ambience.rain).is_equal(out.look.rain)
		assert_dict(out.look.sky).is_equal(WeatherLook.sky(weather if is_wet else "sunset"))
		assert_bool(Ambience.storming).is_equal(weather == "storm")

func test_amber_and_fog_nights_each_have_something_a_clear_one_has_not() -> void:
	var out := _night_out()
	for weather: String in Calendar.WEATHERS:
		out.cast_off(weather)
		assert_float(out.look.afterglow).is_equal(float(weather == "sunset"))
		assert_float(out.look.haze).is_equal(float(weather == "fog"))

func test_a_storm_at_sea_has_lightning_and_the_settings_soften_it() -> void:
	var out := _night_out()
	out.cast_off("storm")
	assert_bool(out.look.signs_stutter()).is_true()
	Ambience.lightning.emit(1.0)
	assert_float(out.look.bolt()).is_equal(1.0)
	out.look.hour = NightOut.NIGHT
	out.barge.position = Vector3(-400, 0, 60)
	out.look._apply()
	assert_float(out.look.state.horizon.b).is_greater(0.7)
	assert_float(out.look.state.city).is_less(0.1)
	out.settings.screen_effects = GameSettings.EFFECTS_REDUCED
	out.apply_settings()
	assert_bool(out.look.signs_stutter()).is_false()
	Ambience.lightning.emit(1.0)
	out.look.lightning.step(0.1)
	assert_float(out.look.lightning.light).is_greater(0.05)
	assert_float(out.look.bolt()).is_zero()
	out.settings.screen_effects = GameSettings.EFFECTS_OFF
	out.apply_settings()
	Ambience.lightning.emit(1.0)
	out.look.lightning.step(0.1)
	assert_float(out.look.lightning.light).is_zero()

func test_a_strike_while_the_game_is_held_does_not_flash_as_it_carries_on() -> void:
	var out := _night_out()
	out.cast_off("storm")
	get_tree().paused = true
	Ambience.lightning.emit(1.0)
	get_tree().paused = false
	assert_float(out.look.lightning.light).is_zero()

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

func test_the_lamp_shines_from_the_tug_until_shes_at_the_console() -> void:
	var out := _night_out()
	out.look.beam_way = Vector2(1, 0)
	out.look.at_work = 0.0
	assert_vector(out.look.beam_now()).is_equal(Vector4(1, 0, 1, out.look.beam_reach))
	var over := out.look.beam_from() - out.barge.hull.global_position
	assert_float(over.y).is_equal_approx(RhodaKit.LAMP_HEIGHT, 0.01)
	out.look.at_work = 1.0
	assert_float(out.look.beam_now().z).is_equal(0.0)

func _hints() -> Array[String]:
	var out := _night_out()
	var sailing := out.hud._hint
	var it := out.night.lying[0]
	out.barge.position = Vector3(it.at.x, 0, it.at.y)
	out._go_to_the_console()
	return [sailing, out.hud._hint]

func test_the_first_night_says_what_to_look_for_and_how_to_hook_it() -> void:
	var hints := _hints()
	assert_str(hints[0]).contains("still water").contains("green buoy")
	assert_str(hints[1]).contains("Where you hook it")

func test_later_nights_leave_the_screen_alone() -> void:
	GameState.flags[GameState.HAS_HAULED] = true
	assert_array(_hints()).is_equal(["", ""])

func test_far_out_the_sea_goes_dark_and_the_city_doesnt() -> void:
	var out := _night_out()
	out.look.hour = NightOut.NIGHT
	out.barge.position = Vector3.ZERO
	out.look._apply()
	var near := out.look.state
	var lit := out.look.skyline
	out.barge.position = Vector3(-400, 0, 60)
	out.look._apply()
	assert_float(out.look.state.deep.b).is_less(near.deep.b * 0.5)
	assert_float(out.look.state.zenith.b).is_less(near.zenith.b * 0.5)
	assert_float(out.look.state.city).is_less(near.city * 0.5)
	assert_vector(out.look.skyline).is_equal(lit).is_equal(Vector2.ONE)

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
