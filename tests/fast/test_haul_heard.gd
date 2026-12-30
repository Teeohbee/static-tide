extends GameSuite
# What you hear from the console, as a haul is played

const STEP := 1.0 / 60.0

var out: NightOut
var heard: Array[String] = []  # Every cue since the console, in order

func before_test() -> void:
	super()
	Zone.cold_open = false
	out = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(out)
	for frame in 3000:
		if not out.fx.is_busy():
			break
		await get_tree().process_frame

func after_test() -> void:
	get_tree().paused = false
	Input.action_release("act")
	Input.action_release("back")
	Zone.back_from_sea = Zone.Back.TITLE
	if is_instance_valid(out):
		out.free()
	Audio.silence()
	super()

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
	_to_the_console()
	await _wait(1.0)
	await _tap("act")
	assert_str(heard[-1]).is_equal("lower_bed")
	assert_array(heard).not_contains(["lower_plip"])
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()

func test_leaving_it_as_it_goes_down_stops_the_line() -> void:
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

func test_a_pause_holds_the_line_where_it_is_and_it_carries_on_after() -> void:
	_to_the_console()
	await _wait(1.0)
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
	out.close_menu_and_resume()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_true()

func test_the_game_going_away_holds_it_too() -> void:
	_to_the_console()
	await _wait(1.0)
	out.focus_pause.hold()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
	out.focus_pause._resume()
	await _wait(0.1)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_true()

func test_giving_up_with_the_line_going_down_ends_it() -> void:
	_to_the_console()
	await _wait(1.0)
	out.open_menu(out.pause_menu())
	await _wait(0.1)
	out.queue_free()
	await _wait(0.1)
	assert_array(Audio.cue_players.filter(func(player: AudioStreamPlayer) -> bool: return player.stream_paused)).is_empty()
	await _wait(0.5)
	assert_bool(Audio.is_cue_playing("lower_cable")).is_false()
