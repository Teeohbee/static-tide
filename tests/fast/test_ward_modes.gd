extends GameSuite
# The ward's modes: one controller per mode, switched with exit and enter, fed the frame's input.

# Remembers what the ward asked of it, standing in for a real mode
class RecordingMode extends WardMode:
	var calls: Array[String] = []

	func enter() -> void:
		calls.append("enter")

	func exit() -> void:
		calls.append("exit")

	func process(_delta: float, _input: WardInput) -> void:
		calls.append("process")

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func test_every_mode_has_a_controller() -> void:
	for mode_name: String in Ward.Mode:
		var controller: WardMode = ward.mode_controllers.get(Ward.Mode[mode_name])
		assert_object(controller).override_failure_message("no controller for %s" % mode_name).is_not_null()

func test_changing_mode_exits_the_old_controller_and_enters_the_new_one() -> void:
	var title_stand_in := RecordingMode.new(ward)
	var log_stand_in := RecordingMode.new(ward)
	ward.mode_controllers[Ward.Mode.TITLE] = title_stand_in
	ward.mode_controllers[Ward.Mode.LOG] = log_stand_in
	ward._set_mode(Ward.Mode.LOG)
	assert_array(title_stand_in.calls).is_equal(["exit"])
	assert_array(log_stand_in.calls).is_equal(["enter"])

func test_only_the_current_mode_handles_the_frame() -> void:
	var title_stand_in := RecordingMode.new(ward)
	var roam_stand_in := RecordingMode.new(ward)
	ward.mode_controllers[Ward.Mode.TITLE] = title_stand_in
	ward.mode_controllers[Ward.Mode.ROAM] = roam_stand_in
	await await_idle_frame()
	await await_idle_frame()
	assert_array(title_stand_in.calls).contains(["process"])
	assert_array(roam_stand_in.calls).is_empty()

func test_act_counts_once_on_the_frame_it_goes_down() -> void:
	assert_bool(WardInput.for_frame(true, false).act_pressed).is_true()
	assert_bool(WardInput.for_frame(true, true).act_pressed).is_false()  # Held
	assert_bool(WardInput.for_frame(true, true).act_down).is_true()
	assert_bool(WardInput.for_frame(false, true).act_pressed).is_false()  # Let go

# --- Fishing in the world (ADR 0004) ---

# A day at the Neon Canal, sailing, with the barge stopped on the spot. A frame first, so a button another test
# pressed isn't still "just pressed".
func _sailing_at_a_spot_by_day() -> void:
	await await_idle_frame()
	ward._start_game(true)
	GameState.hour = 12.0
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.barge.velocity = Vector3.ZERO

func _process_mode(input: WardInput) -> void:
	ward.mode_controllers[ward.mode].process(1.0 / 60.0, input)

func _press_back_in_the_mode() -> void:
	Input.action_press("back")
	_process_mode(WardInput.for_frame(false, false))
	Input.action_release("back")

func test_a_at_a_spot_by_day_fishes_from_the_bow() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	assert_int(ward.mode).is_equal(Ward.Mode.FISH)
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	assert_str(fishing.reel.spot).is_equal("canal")
	assert_object(ward.active_reel()).is_same(fishing.reel)

func _a_offers_at(at: Vector3) -> String:
	ward.barge.position = at
	_process_mode(WardInput.for_frame(false, false))
	return ward.hud.prompt_bar.prompts[0][1]

func test_a_works_the_market_ring_all_over_and_hails_rui_from_beyond_it() -> void:
	await _sailing_at_a_spot_by_day()
	for hours: Array in [[12.0, "Fish at Market Dock"], [Clock.DUSK_START, "Spend the night at Market Dock"]]:
		GameState.hour = hours[0]
		for offset: Vector3 in [Vector3.ZERO, Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3)]:
			assert_str(_a_offers_at(WardPlaces.SPOTS.market + offset)).override_failure_message("%s at %s" % [offset, hours[0]]).is_equal(hours[1])
		assert_str(_a_offers_at(WardRoute.hailing_place(WardPlaces.local("rui"), Ward.LOCAL_RADIUS, Ward.SPOT_RADIUS))).is_equal("Talk to Auntie Rui")

func test_b_with_nothing_on_the_line_goes_back_to_sailing() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	_press_back_in_the_mode()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_object(ward.active_reel()).is_null()

func test_b_with_a_fish_on_the_line_keeps_fishing() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	for state: FishingSession.State in [FishingSession.State.BITE, FishingSession.State.REELING]:
		fishing.reel.session.state = state
		_press_back_in_the_mode()
		assert_int(ward.mode).override_failure_message(str(state)).is_equal(Ward.Mode.FISH)

func test_casting_puts_the_float_out_and_the_camera_follows_the_beat() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.FISH_CAST)
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	_process_mode(WardInput.for_frame(true, false))  # A fresh press arms the cast
	for frame in 20:
		_process_mode(WardInput.for_frame(true, true))
	_process_mode(WardInput.for_frame(false, true))  # Let go: cast
	assert_int(fishing.reel.session.state).is_equal(FishingSession.State.FLYING)
	assert_bool(ward.barge.line_out).is_true()
	assert_bool(ward.barge.is_casting()).is_true()
	assert_array(Audio.cue_history).contains(["rod_swish"])
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.FISH_FLOAT)
	fishing.reel.session.state = FishingSession.State.REELING
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.FISH_FIGHT)

func _bite_from(fish_id: String) -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	var session := (ward.mode_controllers[Ward.Mode.FISH] as FishMode).reel.session
	session.fish = FishDb.get_fish(fish_id)
	ward.barge.show_line(ward.barge.cast_point(15.0))
	session.state = FishingSession.State.WAITING
	session.wait_left = 0.0
	Haptics.history.clear()
	_process_mode(WardInput.for_frame(false, false))
	assert_int(session.state).is_equal(FishingSession.State.BITE)

func test_the_bite_shows_and_feels_like_the_fish_that_has_the_bait() -> void:
	var bites := {"glowfin_minnow": ["light", "bite"], "rustback_catfish": ["heavy", "bite_heavy"], "petal_ray": ["rare", "bite_rare"]}
	for fish_id: String in bites:
		await _bite_from(fish_id)
		assert_str(ward.barge.swirl.kind).is_equal(bites[fish_id][0])
		assert_array(Haptics.history).is_equal([bites[fish_id][1]])

func test_a_heavy_bite_takes_the_float_under_and_hooking_it_closes_the_swirl() -> void:
	await _bite_from("rustback_catfish")
	for frame in 30:
		ward.barge.swirl.advance(1.0 / 60.0)
		ward._animate_world(1.0 / 60.0)
	assert_float(ward.barge.bobber.global_position.y).is_less(-0.4)
	_process_mode(WardInput.for_frame(true, false))
	assert_str(ward.barge.swirl.kind).is_empty()

func test_the_strike_knocks_jolts_and_snaps_the_rod_up() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	var session := fishing.reel.session
	session.fish = FishDb.get_fish("chrome_carp")
	ward.barge.show_line(ward.barge.cast_point(15.0))
	session.state = FishingSession.State.BITE
	session.bite_left = session.bite_window
	Haptics.history.clear()
	_process_mode(WardInput.for_frame(true, false))  # Hook it
	assert_int(session.state).is_equal(FishingSession.State.REELING)
	assert_array(Audio.cue_history).contains(["hook_thunk"])
	assert_array(Haptics.history).contains(["hook"])
	assert_float(ward.barge.rod.rotation.x).is_greater(Barge.ROD_FIGHT)

func test_a_fish_reeled_right_in_comes_to_the_bow_not_under_the_hull() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	var session := fishing.reel.session
	session.fish = FishDb.get_fish("chrome_carp")
	ward.barge.show_line(ward.barge.cast_point(15.0))
	session.state = FishingSession.State.REELING
	session.state_detail = ""
	session.distance = 0.0
	for frame in 120:
		ward._animate_world(1.0 / 60.0)
	var ahead := (ward.barge.bobber.global_position - ward.barge.global_position).dot(ward.barge.forward())
	assert_float(ahead).is_greater(Barge.BOW_TIP)

func test_a_catch_is_lifted_aboard_then_its_card_comes_up_and_the_next_cast_clears_both() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	var fishing: FishMode = ward.mode_controllers[Ward.Mode.FISH]
	var session := fishing.reel.session
	session.fish = FishDb.get_fish("chrome_carp")
	session.weight = 2.0
	session.state = FishingSession.State.CAUGHT
	Haptics.history.clear()
	_process_mode(WardInput.for_frame(false, false))
	assert_bool(ward.barge.has_catch()).is_true()
	assert_bool(ward.catch_card.visible).is_false()  # Still in the air
	assert_int(ward.camera_shot()).is_equal(CameraRig.Shot.FISH_LAND)
	for frame in int(ReelApp.LIFT_SECONDS * 60.0) + 2:
		_process_mode(WardInput.for_frame(false, false))
	assert_bool(ward.catch_card.visible).is_true()
	assert_str(ward.catch_card.stamp_text()).is_equal("NEW ENTRY")
	assert_array(Haptics.history).contains(["catch_big"])
	for frame in int(ReelApp.IGNORE_PRESSES_SECONDS * 60.0) + 2:
		_process_mode(WardInput.for_frame(false, false))
	_process_mode(WardInput.for_frame(true, false))  # Done with the card
	assert_int(fishing.reel.screen).is_equal(ReelApp.Screen.CASTING)
	_process_mode(WardInput.for_frame(true, false))
	for frame in 20:
		_process_mode(WardInput.for_frame(true, true))
	_process_mode(WardInput.for_frame(false, true))  # The next cast
	assert_bool(ward.catch_card.visible).is_false()
	assert_bool(ward.barge.has_catch()).is_false()

func test_the_terminal_still_opens_beside_a_spot() -> void:
	await _sailing_at_a_spot_by_day()
	ward.open_terminal()
	assert_int(ward.mode).is_equal(Ward.Mode.TERMINAL)

func test_fishing_clears_the_frame_for_the_instruments() -> void:
	await _sailing_at_a_spot_by_day()
	_process_mode(WardInput.for_frame(true, false))
	assert_bool(ward.fishing_hud.visible).is_true()
	assert_bool(ward.hud.readout_visible).is_false()
	_process_mode(WardInput.for_frame(false, true))
	assert_object(ward.fishing_hud.session).is_not_null()
	_press_back_in_the_mode()
	assert_bool(ward.fishing_hud.visible).is_false()
	assert_bool(ward.hud.readout_visible).is_true()

func test_sailing_and_walking_answer_a_lighter_touch_than_the_menus() -> void:
	Input.action_press("move_right", 0.2)
	var stick := WardInput.new().stick()
	Input.action_release("move_right")
	assert_float(stick.x).is_greater(0.0)
	assert_float(stick.y).is_equal(0.0)

func test_the_stick_curve_gives_fine_control_near_the_middle() -> void:
	assert_float(WardInput.shaped(Vector2(0.5, 0)).length()).is_equal_approx(0.33, 0.01)
	assert_vector(WardInput.shaped(Vector2(0, -1))).is_equal_approx(Vector2(0, -1), Vector2.ONE * 0.0001)
	assert_vector(WardInput.shaped(Vector2.ZERO)).is_equal(Vector2.ZERO)

func test_the_stick_curve_keeps_the_direction() -> void:
	var raw := Vector2(0.3, -0.4)
	assert_float(WardInput.shaped(raw).normalized().dot(raw.normalized())).is_equal_approx(1.0, 0.0001)

func test_the_stick_curve_never_goes_past_full() -> void:
	assert_float(WardInput.shaped(Vector2(1, 1)).length()).is_equal_approx(1.0, 0.0001)

func test_the_triggers_are_the_throttle_and_the_stick_the_rudder() -> void:
	ward._start_game(true)
	var from := ward.barge.position
	Input.action_press("throttle")
	for frame in 60:
		_process_mode(WardInput.new())
	Input.action_release("throttle")
	assert_float((ward.barge.position - from).dot(ward.barge.forward())).is_greater(1.0)
	ward.barge.velocity = Vector3.ZERO
	from = ward.barge.position
	Input.action_press("astern")
	for frame in 60:
		_process_mode(WardInput.new())
	Input.action_release("astern")
	assert_float((ward.barge.position - from).dot(ward.barge.forward())).is_less(-0.5)
	var heading := ward.barge.heading
	Input.action_press("move_left")
	_process_mode(WardInput.new())
	Input.action_release("move_left")
	assert_float(angle_difference(heading, ward.barge.heading)).is_greater(0.0)

func test_the_fisher_goes_to_the_bow_to_fish_and_back_to_the_helm() -> void:
	await _sailing_at_a_spot_by_day()
	assert_bool(ward.barge.at_helm).is_true()
	_process_mode(WardInput.for_frame(true, false))
	await _until_the_blink_is_over()
	assert_bool(ward.barge.at_helm).is_false()
	_press_back_in_the_mode()
	await _until_the_blink_is_over()
	assert_bool(ward.barge.at_helm).is_true()

func _until_the_blink_is_over() -> void:
	for frame in 60:
		await get_tree().process_frame
