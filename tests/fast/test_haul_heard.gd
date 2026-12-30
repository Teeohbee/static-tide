extends GameSuite
# What you hear from the console, as a haul is played

const STEP := 1.0 / 60.0

var out: NightOut
var heard: Array[String] = []  # Every cue since the console, in order
var _endless: Array[AudioStreamOggVorbis] = []

func before_test() -> void:
	super()
	if not is_instance_valid(out):
		out = (load(NightOut.SCENE) as PackedScene).instantiate()
		add_child(out)
	out.cast_off("clear")
	Audio.tracked_barge = out.barge
	while out.fx.is_busy():
		await get_tree().process_frame

func after_test() -> void:
	get_tree().paused = false
	Input.action_release("act")
	Input.action_release("back")
	if is_instance_valid(out):
		out.menu.close()
		out._leave_the_console()
	Audio.silence()
	for stream in _endless:
		stream.loop = false
	_endless.clear()
	super()

func after() -> void:
	if is_instance_valid(out):
		out.free()
	await super()

func _to_the_console(thing: SalvageThing = null) -> void:
	var it := out.night.lying[0]
	if thing != null:
		it.thing = thing
	out.barge.position = Vector3(it.at.x, 0, it.at.y)
	out.barge.velocity = Vector3.ZERO
	Audio.clear_cue_history()
	heard.clear()
	out._go_to_the_console()
	_listen()

func _listen() -> void:
	heard.append_array(Audio.cue_history)
	Audio.cue_history.clear()

func _wait(seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		await get_tree().process_frame
		_listen()

# Sounds keep real time and the frames don't, so these go on until the game stops them
func _never_end(cues: Array[String]) -> void:
	for cue in cues:
		for stream: AudioStreamOggVorbis in Audio.streams_for_cue(cue):
			stream.loop = true
			_endless.append(stream)

func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(0.05)
	Input.action_release(action)
	await _wait(0.05)

func test_the_line_going_down_is_heard_a_step_at_a_time() -> void:
	_to_the_console()
	await _wait(1.2)
	assert_array(heard).is_equal(["lower_swing", "lower_ratchet", "lower_cable"])
	await _wait(1.5)
	assert_array(heard).contains(["lower_plip"])
	assert_str(heard[-1]).is_equal("lower_bed")

func test_skipping_the_line_going_down_goes_straight_to_the_bed() -> void:
	_never_end(["lower_cable"])
	_to_the_console()
	await _wait(1.0)
	await _tap("act")
	assert_str(heard[-1]).is_equal("lower_bed")
	assert_array(heard).not_contains(["lower_plip"])
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()

func test_leaving_it_as_it_goes_down_stops_the_line() -> void:
	_never_end(["lower_cable"])
	_to_the_console()
	await _wait(1.0)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_true()
	await _tap("back")
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
	assert_array(heard).not_contains(["lower_bed"])

func test_hooking_it_pulling_it_free_and_setting_it_down_are_heard() -> void:
	_to_the_console(SalvageThing.named("Battery stack"))
	await _wait(2.6)
	Input.action_press("act")
	await _wait(0.1)
	assert_array(heard).contains(["hook_bite"]).not_contains(["silt_free"])
	await _wait(1.6)
	assert_array(heard).contains(["silt_free"]).not_contains(["set_down"])
	Input.action_release("act")
	await _wait(5.0)
	assert_array(heard).contains(["set_down"])

# Hooks something and lifts it for some seconds, and leaves A held
func _lift(seconds: float, thing := "Tin trunk") -> SteerHaul:
	_to_the_console(SalvageThing.named(thing))
	out.drop.skip()
	await _wait(0.1)
	var haul := out.night.current.haul
	for storey: SteerHaul.Storey in haul.storeys:
		storey.left = -20.0
		storey.right = 20.0
	Input.action_press("act")
	await _wait(seconds)
	return haul

func test_the_winch_turns_while_you_lift_and_winds_down_when_you_let_go() -> void:
	await _lift(2.0)
	assert_array(Audio.held_cues()).contains(["winch_growl_old", "cable_strain"])
	assert_array(heard).contains(["winch_click_old"])
	Input.action_release("act")
	await _wait(1.5)
	assert_array(Audio.held_cues()).not_contains(["winch_growl_old", "cable_strain"]).contains(["brake_whirr"])
	assert_array(heard).contains(["brake_tick"])
	Input.action_press("act")
	await _wait(0.6)
	assert_array(Audio.held_cues()).not_contains(["brake_whirr"])
	assert_array(heard).contains(["brake_catch"])

func test_the_silt_is_heard_as_it_holds_on_and_stops_once_its_free() -> void:
	await _lift(0.8, "Battery stack")
	assert_array(Audio.held_cues()).contains(["silt_strain"])
	await _wait(1.5)
	assert_array(Audio.held_cues()).not_contains(["silt_strain"])

func test_the_winch_you_bought_is_the_one_you_hear() -> void:
	out.sound = null
	GameState.upgrades = {"haul_winch": 2}
	out.cast_off("clear")
	await _lift(1.5)
	assert_array(Audio.held_cues()).contains(["winch_growl_tram"]).not_contains(["winch_growl_old"])

func test_a_pause_or_the_game_going_away_quietens_the_winch_and_it_picks_up_after() -> void:
	await _lift(1.0)
	out.open_menu(out.pause_menu())
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_empty()
	Input.action_release("act")
	out.close_menu_and_resume()
	await _wait(0.1)
	Input.action_press("act")
	await _wait(0.6)
	assert_array(Audio.held_cues()).contains(["winch_growl_old"])
	out.focus_pause.hold()
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_empty()

func test_giving_up_or_going_home_in_the_middle_of_a_lift_leaves_nothing_running() -> void:
	await _lift(1.0)
	assert_array(Audio.held_cues()).is_not_empty()
	out.queue_free()
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_empty()

# Lifts it into a floor that catches it this far in
func _knock(thing: String, deep: float) -> void:
	var haul := await _lift(0.6, thing)
	for frame in 600:
		if haul.hurt > 0.0:
			break
		for storey: SteerHaul.Storey in haul.storeys:
			storey.left = SteerHaul.bounds(haul.outline()).position.x + deep
		await _wait(STEP)
	await _wait(0.1)

func test_a_bump_is_a_thud_and_a_crack() -> void:
	await _knock("Tin trunk", 5.0)
	assert_array(heard).contains(["bump", "crack_metal_1"]).not_contains(["bump_safe", "scrape"])

func test_a_treasure_rings_when_its_bumped() -> void:
	await _knock("Arcade cabinet", 5.0)
	assert_array(heard).contains(["bump_soft", "bump_safe"]).not_contains(["bump"])

func test_a_scrape_is_only_a_scrape() -> void:
	await _knock("Tin trunk", 0.2)
	assert_array(heard).contains(["scrape"]).not_contains(["bump"])

func _bring_up(thing: String, looks_for: float) -> void:
	var haul := await _lift(2.0, thing)
	haul.lift = maxf(haul.lift, 34.0)
	for frame in 300:
		if out.night.stage == HaulNight.Stage.UP:
			break
		await _wait(STEP)
	Input.action_release("act")
	assert_int(out.night.stage).is_equal(HaulNight.Stage.UP)
	await _wait(looks_for)

func test_coming_up_pours_then_drips_and_says_what_it_was() -> void:
	await _bring_up("Tin trunk", 0.5)
	assert_array(heard).contains(["surface_rise", "surface_mid"]).not_contains(["found_salvage"])
	assert_array(Audio.held_cues()).not_contains(["winch_growl_old", "cable_strain"])
	await _wait(2.0)
	assert_array(heard).contains(["found_salvage"])
	assert_array(Audio.held_cues()).is_equal(["surface_drips"])

func test_stowing_it_ends_the_water() -> void:
	_never_end(["surface_heavy"])
	await _bring_up("Battery stack", 2.5)
	assert_bool(Audio.is_cue_playing("surface_heavy")).is_true()
	await _tap("act")
	assert_str(heard[-1]).is_equal("stow_heavy")
	await _wait(0.6)
	assert_bool(Audio.is_cue_playing("surface_heavy")).is_false()
	assert_array(Audio.held_cues()).is_empty()

func test_a_lost_thing_plays_its_owners_tune() -> void:
	await _bring_up("Big soup pot", 1.5)
	assert_array(heard).contains(["found_rui"]).not_contains(["found_salvage", "gift"])

func test_a_pause_with_it_hanging_there_holds_the_water_and_the_tune() -> void:
	_never_end(["surface_heavy", "found_rui"])
	await _bring_up("Big soup pot", 2.5)
	out.open_menu(out.pause_menu())
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_empty()
	for cue: String in ["surface_heavy", "found_rui"]:
		assert_bool(Audio.is_cue_playing(cue)).override_failure_message(cue).is_false()
	out.close_menu_and_resume()
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_equal(["surface_drips"])
	for cue: String in ["surface_heavy", "found_rui"]:
		assert_bool(Audio.is_cue_playing(cue)).override_failure_message(cue).is_true()

func test_letting_go_just_under_the_surface_stops_the_rising_water() -> void:
	_never_end(["surface_rise"])
	var haul := await _lift(2.0)
	haul.lift = 34.0
	for frame in 120:
		if "surface_rise" in heard:
			break
		await _wait(STEP)
	assert_bool(Audio.is_cue_playing("surface_rise")).is_true()
	Input.action_release("act")
	for frame in 60:
		if not out.sound.is_surfacing:
			break
		await _wait(STEP)
	await _wait(0.05)
	assert_int(out.night.stage).is_equal(HaulNight.Stage.HAULING)
	assert_bool(Audio.is_cue_playing("surface_rise")).is_false()

func test_giving_up_the_night_with_something_hanging_there_ends_all_of_it() -> void:
	_never_end(["surface_heavy", "found_rui"])
	await _bring_up("Big soup pot", 2.5)
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	out.current_menu.choose("give_up")
	for frame in 1200:
		if not is_instance_valid(out):
			break
		await _wait(STEP)
	var home := get_child(-1) as Home
	assert_object(home).is_not_null()
	await _wait(0.6)
	assert_array(Audio.held_cues()).is_empty()
	for cue: String in ["surface_heavy", "found_rui"]:
		assert_bool(Audio.is_cue_playing(cue)).override_failure_message(cue).is_false()
	assert_array(Audio.cue_players.filter(func(player: AudioStreamPlayer) -> bool: return player.stream_paused)).is_empty()
	home.free()

func test_a_pause_holds_the_line_where_it_is_and_it_carries_on_after() -> void:
	_never_end(["lower_cable"])
	_to_the_console()
	await _wait(1.0)
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
	out.close_menu_and_resume()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_true()

func test_the_game_going_away_holds_it_too() -> void:
	_never_end(["lower_cable"])
	_to_the_console()
	await _wait(1.0)
	out.focus_pause.hold()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
	out.focus_pause._resume()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_true()

func test_giving_up_with_the_line_going_down_ends_it() -> void:
	_never_end(["lower_cable"])
	_to_the_console()
	await _wait(1.0)
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	out.queue_free()
	await _wait(0.1)
	assert_array(Audio.cue_players.filter(func(player: AudioStreamPlayer) -> bool: return player.stream_paused)).is_empty()
	await _wait(0.5)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
