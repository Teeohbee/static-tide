extends GdUnitTestSuite
# The RELAY app's screens, played headless against a small fixture script set

const FIXTURE := "res://tests/fixtures/relay_app_scripts.json"

var state: FakeRelayState

func before() -> void:
	RelayScripts.use_file(FIXTURE)

func after() -> void:
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

func before_test() -> void:
	state = FakeRelayState.new()

func new_app(flags: Dictionary = {}) -> RelayApp:
	var app := RelayApp.new(state, RelayScripts.all_scripts(), flags)
	app.played.connect(state.mark_played)
	app.start()
	return app

# Presses act until the app wants a reply or has nothing left to show
func read_on(app: RelayApp) -> void:
	for press in 20:
		if app.screen != RelayApp.Screen.READING:
			return
		app.press_act()

func test_opening_queues_what_is_due_calls_first() -> void:
	var app := new_app()
	assert_array(app.queue.map(func(relay_script: Dictionary) -> String: return relay_script.id)).is_equal(["harbour_hello", "buoy_tide"])
	assert_int(app.screen).is_equal(RelayApp.Screen.READING)
	assert_str(app.contact_display().caller_id).is_equal("HARBOUR DESK")
	assert_str(app.lines[0].text).is_equal("harbour desk. your barge is on our books now.")

func test_with_nothing_due_it_says_so() -> void:
	state.played_script_ids.assign(["harbour_hello", "buoy_tide"])
	var app := new_app()
	assert_int(app.screen).is_equal(RelayApp.Screen.NOTHING_NEW)
	assert_bool(app.can_leave()).is_true()

func test_act_reads_on_until_the_replies() -> void:
	var app := new_app()
	read_on(app)
	assert_int(app.screen).is_equal(RelayApp.Screen.REPLYING)
	assert_array(app.options).is_equal(["thanks.", "what books?"])

func test_moving_picks_a_reply_and_act_sends_it() -> void:
	var app := new_app()
	read_on(app)
	app.move(1)
	assert_int(app.selected).is_equal(1)
	app.move(1)
	assert_int(app.selected).is_equal(1)  # No wrap past the last reply
	app.press_act()
	assert_dict(app.lines[-2]).is_equal({"who": RelayRunner.PLAYER, "text": "what books?"})
	assert_str(app.lines[-1].text).is_equal("the ones that matter.")

func test_a_finished_script_is_marked_played_and_the_next_one_starts() -> void:
	var app := new_app()
	read_on(app)
	app.press_act()  # thanks.
	app.press_act()  # "desk out."
	app.press_act()  # The end: the call is marked played and the text starts
	assert_array(state.played_script_ids).is_equal(["harbour_hello"])
	assert_str(app.current_script_id()).is_equal("buoy_tide")
	assert_str(app.lines[0].text).is_equal("tide high at 0400. hold your mooring.")
	app.press_act()
	assert_array(state.played_script_ids).is_equal(["harbour_hello", "buoy_tide"])
	assert_int(app.screen).is_equal(RelayApp.Screen.NOTHING_NEW)

func test_a_forced_call_cant_be_left() -> void:
	var app := new_app()
	assert_bool(app.can_leave()).is_false()

func test_leaving_an_unforced_script_plays_it_out_unanswered() -> void:
	state.played_script_ids.assign(["harbour_hello", "buoy_tide"])
	state.runs = 1
	var app := new_app()
	assert_str(app.current_script_id()).is_equal("harbour_after_dive")
	assert_bool(app.can_leave()).is_true()
	app.leave()
	assert_array(state.played_script_ids).contains(["harbour_after_dive"])

func test_lines_follow_how_the_last_dive_went() -> void:
	state.played_script_ids.assign(["harbour_hello", "buoy_tide", "harbour_after_dive"])
	state.runs = 2
	assert_str(new_app({RelayScripts.FLAG_LAST_DIVE_SNAPPED: true}).lines[0].text).is_equal("lost a line last night?")
	assert_str(new_app({RelayScripts.FLAG_LAST_DIVE_SNAPPED: false}).lines[0].text).is_equal("clean night. good.")

func test_a_script_with_nothing_to_say_still_counts_as_played() -> void:
	state.played_script_ids.assign(["harbour_hello", "buoy_tide", "harbour_after_dive", "harbour_snap_check"])
	state.runs = 3
	var app := new_app({RelayScripts.FLAG_LAST_DIVE_SNAPPED: false})
	assert_array(state.played_script_ids).contains(["harbour_snap_only"])
	assert_int(app.screen).is_equal(RelayApp.Screen.NOTHING_NEW)

func test_a_night_with_a_snapped_line_sets_the_flag_for_the_relay() -> void:
	GameState.reset()
	var real_path := GameState.save_file_path
	GameState.save_file_path = "user://test_relay_snap_flag.json"
	GameState.start_night("drain")
	var dive := GameState.night_dive
	for haul_index in GameState.HAULS_A_NIGHT:
		dive.begin_haul()
		dive.haul.outcome = HaulSim.SNAP if haul_index == 0 else HaulSim.CLEAN
		dive.haul.phase = HaulSim.DONE
		GameState.record_landing(dive.finish_haul())
	assert_bool(GameState.relay_flags()[RelayScripts.FLAG_LAST_DIVE_SNAPPED]).is_true()
	DirAccess.remove_absolute(GameState.save_file_path)
	GameState.save_file_path = real_path
	GameState.reset()

func test_the_game_plays_its_own_relay_lines_not_deadcasts() -> void:
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)
	assert_array(RelayScripts.contact_ids()).contains(["marta"])
	assert_array(RelayScripts.contact_ids()).not_contains(["okeke", "axiom_credit"])
	RelayScripts.use_file(FIXTURE)

func test_the_game_state_answers_the_relay_questions() -> void:
	GameState.reset()
	var relay_state := GameRelayState.new()
	assert_bool(relay_state.has_played("harbour_hello")).is_false()
	GameState.mark_relay_played("harbour_hello")
	assert_bool(relay_state.has_played("harbour_hello")).is_true()
	assert_int(relay_state.run_count()).is_equal(0)
	GameState.dives_done = 2
	assert_int(relay_state.run_count()).is_equal(2)
	assert_bool(relay_state.has_fished_zone("drain")).is_false()
	GameState.dive_found["drain"] = {}
	assert_bool(relay_state.has_fished_zone("drain")).is_true()
	assert_int(relay_state.pressure_level()).is_equal(0)
	assert_bool(relay_state.has_won()).is_false()
	GameState.reset()

func test_finishing_the_last_haul_of_a_night_counts_a_dive() -> void:
	GameState.reset()
	var real_path := GameState.save_file_path
	GameState.save_file_path = "user://test_relay_dives_done.json"
	GameState.start_night("drain")
	var dive := GameState.night_dive
	for haul_index in GameState.HAULS_A_NIGHT:
		dive.begin_haul()
		dive.haul.outcome = HaulSim.CLEAN
		dive.haul.phase = HaulSim.DONE
		GameState.record_landing(dive.finish_haul())
	assert_int(GameState.dives_done).is_equal(1)
	DirAccess.remove_absolute(GameState.save_file_path)
	GameState.save_file_path = real_path
	GameState.reset()
