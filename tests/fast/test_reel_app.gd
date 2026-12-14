extends GameSuite
# Day fishing at the terminal: the REEL app plays FishingSession's casts for the spot the barge is at. Charge and
# cast with act, change bait with left and right while charging, hook the bite, reel it in. A catch goes in the log
# and the cooler and shows until act; a lost fish says why, and the next cast is ready.

func app_at(spot: String) -> ReelApp:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return ReelApp.new(spot, rng)

func test_without_a_spot_there_is_nothing_to_fish() -> void:
	var app := app_at("")
	assert_int(app.screen).is_equal(ReelApp.Screen.NO_SPOT)
	assert_bool(app.can_leave()).is_true()

func test_at_a_spot_a_cast_is_ready_with_a_fish_from_there() -> void:
	var app := app_at("canal")
	assert_int(app.screen).is_equal(ReelApp.Screen.CASTING)
	assert_int(app.session.state).is_equal(FishingSession.State.CHARGING)
	assert_bool(app.session.fish.spots.has("canal")).is_true()

func test_holding_act_charges_and_letting_go_casts() -> void:
	var app := app_at("canal")
	app.tick(0.1, false, false)  # The press that opened the app is long gone
	app.tick(0.3, true, true)
	assert_float(app.session.power).is_greater(0.0)
	app.tick(0.05, false, false)
	assert_int(app.session.state).is_equal(FishingSession.State.FLYING)
	assert_array(app.last_events).contains(["cast"])
	app.tick(FishingSession.MAX_FLIGHT_SECONDS, false, false)
	assert_int(app.session.state).is_equal(FishingSession.State.WAITING)
	assert_array(app.last_events).contains(["plop"])

func test_the_press_that_opened_the_app_does_not_cast() -> void:
	var app := app_at("canal")
	app.tick(0.05, true, false)  # Still held from picking REEL, but never freshly pressed here
	app.tick(0.05, false, false)
	assert_int(app.session.state).is_equal(FishingSession.State.CHARGING)

func test_left_and_right_change_bait_only_while_charging() -> void:
	GameState.bait["shrimp"] = 3
	var app := app_at("canal")
	var first := GameState.current_bait
	assert_bool(app.move_sideways(1)).is_true()
	assert_str(GameState.current_bait).is_not_equal(first)
	app.session.state = FishingSession.State.REELING
	var during_the_reel := GameState.current_bait
	assert_bool(app.move_sideways(1)).is_false()  # Left and right steer now, and make no click
	assert_str(GameState.current_bait).is_equal(during_the_reel)

func test_a_landed_fish_is_logged_and_shown_until_act() -> void:
	var app := app_at("canal")
	var landed: Array = []
	app.landed.connect(func(): landed.append(true))
	var fish_id: String = app.session.fish.id
	app.session.state = FishingSession.State.CAUGHT
	app.tick(0.016, false, false)
	assert_int(app.screen).is_equal(ReelApp.Screen.LANDED)
	assert_bool(GameState.caught.has(fish_id)).is_true()
	assert_str(app.last_catch.fish.id).is_equal(fish_id)
	assert_array(landed).has_size(1)
	assert_array(app.last_events).contains(["catch"])
	app.tick(0.016, true, true)  # A tap meant for the reel, a frame after the catch
	assert_int(app.screen).is_equal(ReelApp.Screen.LANDED)
	assert_bool(app.showing_card()).is_false()  # Still coming up out of the water
	app.tick(ReelApp.LIFT_SECONDS, false, false)
	assert_bool(app.showing_card()).is_true()
	assert_array(app.last_events).contains(["card"])
	app.tick(0.016, true, true)  # Too soon after the card came up
	assert_int(app.screen).is_equal(ReelApp.Screen.LANDED)
	app.tick(ReelApp.IGNORE_PRESSES_SECONDS, false, false)
	app.tick(0.016, true, true)
	assert_int(app.screen).is_equal(ReelApp.Screen.CASTING)
	assert_int(app.session.state).is_equal(FishingSession.State.CHARGING)

func test_the_catch_weighs_what_was_rolled_at_the_hook() -> void:
	var app := app_at("canal")
	app.session.power = 0.5
	app.session.cast()
	app.session.state = FishingSession.State.BITE
	app.session.update(1.0 / 60.0, true, true, 0.0, 0.0)
	var hooked_weight := app.session.weight
	assert_float(hooked_weight).is_greater(0.0)
	app.session.state = FishingSession.State.CAUGHT
	app.tick(0.016, false, false)
	assert_float(app.last_catch.weight).is_equal(hooked_weight)

func test_easy_reel_reaches_every_cast() -> void:
	ReelApp.easy_reel = true
	var app := app_at("canal")
	ReelApp.easy_reel = false
	assert_bool(app.session.easy).is_true()

func test_a_lost_fish_says_why_and_the_next_cast_is_ready() -> void:
	var app := app_at("canal")
	app.session.lost_reason = "snapped"
	app.session.state = FishingSession.State.LOST
	app.tick(0.016, false, false)
	assert_array(app.last_events).contains(["lose"])
	assert_str(app.message).is_not_empty()
	assert_int(app.screen).is_equal(ReelApp.Screen.CASTING)
	assert_int(app.session.state).is_equal(FishingSession.State.CHARGING)

func test_you_cannot_walk_away_from_a_fish_on_the_line() -> void:
	var app := app_at("canal")
	assert_bool(app.can_leave()).is_true()
	app.session.state = FishingSession.State.BITE
	assert_bool(app.can_leave()).is_false()
	app.session.state = FishingSession.State.REELING
	assert_bool(app.can_leave()).is_false()

# --- on the terminal ---

func test_the_terminal_runs_reel() -> void:
	assert_int(TerminalScreen.APPS.find_custom(func(app): return app.id == "reel")).is_not_equal(-1)

func test_reel_opens_for_the_spot_the_barge_is_at() -> void:
	var screen: TerminalScreen = auto_free(TerminalScreen.new())
	add_child(screen)
	screen.spot_here = "drain"
	screen.selected = TerminalScreen.APPS.find_custom(func(app): return app.id == "reel")
	screen.pick()
	assert_object(screen.reel_app).is_not_null()
	assert_str(screen.reel_app.spot).is_equal("drain")
	assert_bool(screen.close_app()).is_true()
	assert_object(screen.reel_app).is_null()

func test_no_fishing_during_a_night_dive() -> void:
	var screen: TerminalScreen = auto_free(TerminalScreen.new())
	add_child(screen)
	screen.spot_here = "drain"
	GameState.start_night("drain")
	screen.selected = TerminalScreen.APPS.find_custom(func(app): return app.id == "reel")
	screen.pick()
	assert_object(screen.reel_app).is_null()
	assert_str(screen.status_label.text).contains("dive")

func test_the_view_has_words_for_every_moment_of_a_cast() -> void:
	var view: ReelView = auto_free(ReelView.new())
	view.app = app_at("")
	assert_array(view.status_lines()).is_not_empty()
	view.app = app_at("canal")
	for state in [FishingSession.State.CHARGING, FishingSession.State.WAITING, FishingSession.State.BITE,
			FishingSession.State.REELING]:
		view.app.session.state = state
		assert_array(view.status_lines()).override_failure_message(str(state)).is_not_empty()
	view.app.session.state = FishingSession.State.CAUGHT
	view.app.tick(0.016, false, false)
	assert_str(view.status_lines()[0]).starts_with("CAUGHT")

func test_steering_on_reel_never_moves_the_home_screen_selection() -> void:
	var screen: TerminalScreen = auto_free(TerminalScreen.new())
	add_child(screen)
	screen.spot_here = "canal"
	screen.open_app("reel")
	var reel_row := screen.selected
	screen.move(1)
	screen.move(-1)
	screen.move(1)
	assert_int(screen.selected).is_equal(reel_row)

func test_a_spooked_fish_is_replaced_by_another_from_the_spot() -> void:
	var app := app_at("canal")
	app.session.power = 0.5
	app.session.cast()
	app.tick(FishingSession.MAX_FLIGHT_SECONDS + 0.01, false, false)
	app.tick(0.016, true, true)  # Yank the line
	assert_array(app.last_events).contains(["spooked"])
	assert_int(app.session.state).is_equal(FishingSession.State.WAITING)
	assert_bool(app.session.fish.spots.has("canal")).is_true()

# --- The reveal ---

func _land(app: ReelApp, id: String, weight: float) -> void:
	app.session.fish = FishDb.get_fish(id)
	app.session.weight = weight
	app.session.state = FishingSession.State.CAUGHT
	app.tick(0.016, false, false)

func test_the_lift_can_be_skipped_but_not_at_once() -> void:
	var app := app_at("canal")
	_land(app, "chrome_carp", 2.0)
	app.tick(0.016, true, true)
	assert_bool(app.showing_card()).is_false()
	app.tick(ReelApp.LIFT_SKIP_AFTER, false, false)
	app.tick(0.016, true, true)
	assert_bool(app.showing_card()).is_true()
	assert_int(app.screen).is_equal(ReelApp.Screen.LANDED)  # The skip didn't also dismiss the card

func test_a_landed_catch_says_what_it_means() -> void:
	var app := app_at("canal")
	_land(app, "chrome_carp", 2.0)
	assert_bool(app.last_catch.is_new).is_true()
	assert_bool(app.last_catch.is_record).is_false()
	assert_float(app.last_catch.old_best).is_equal(0.0)
	assert_int(app.last_catch.count).is_equal(1)
	app._new_cast()
	_land(app, "chrome_carp", 3.0)
	assert_bool(app.last_catch.is_new).is_false()
	assert_bool(app.last_catch.is_record).is_true()
	assert_float(app.last_catch.old_best).is_equal(2.0)
	assert_int(app.last_catch.count).is_equal(2)

func test_after_the_tenth_of_a_kind_the_card_is_compact_and_moves_on_by_itself() -> void:
	var app := app_at("canal")
	for i in ReelApp.COMPACT_AFTER:
		_land(app, "chrome_carp", 5.0 - i * 0.1)
		assert_bool(app.last_catch.compact).override_failure_message("catch %d" % (i + 1)).is_false()
		app._new_cast()
	_land(app, "chrome_carp", 1.0)
	assert_bool(app.last_catch.compact).is_true()
	app.tick(ReelApp.LIFT_SECONDS, false, false)
	app.tick(ReelApp.COMPACT_SECONDS, false, false)
	assert_int(app.screen).is_equal(ReelApp.Screen.CASTING)
	# A record is never compact
	app._new_cast()
	_land(app, "chrome_carp", 9.0)
	assert_bool(app.last_catch.compact).is_false()
