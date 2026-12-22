extends GdUnitTestSuite
# The Signal trace app's screens, played headless: ready, hauling, the landing card, the night over

const STEP_SECONDS := 1.0 / 30.0
const STEP_LIMIT := 30 * 120
const POOL := [
	{"id": "ledger", "kind": "salvage", "title": "Tram depot ledger", "words": [], "credits": 40, "profile": "steady"},
	{"id": "notice", "kind": "lore", "title": "Sluice notice", "words": ["BELL", "SLUICE"], "profile": "steady"},
]

func new_app(hauls := 2) -> TraceApp:
	return TraceApp.new(DiveSession.new("drain", POOL, {}, hauls, "normal", HaulSim.ParkMiller.new(7)))

# Plays the haul under way with the expert bot until it lands or snaps
func play_haul(app: TraceApp) -> void:
	var memory := {}
	var steps := 0
	while app.screen == TraceApp.Screen.HAULING and steps < STEP_LIMIT:
		app.tick(STEP_SECONDS, HaulSim.expert_play(app.dive.haul, memory), false)
		steps += 1

func surface(app: TraceApp) -> void:
	while app.screen == TraceApp.Screen.SURFACING:
		app.tick(STEP_SECONDS, false, false)

func view_of(app: TraceApp) -> TraceView:
	var view: TraceView = auto_free(TraceView.new())
	view.app = app
	return view

func test_it_opens_ready_to_haul() -> void:
	var app := new_app()
	assert_int(app.screen).is_equal(TraceApp.Screen.READY)
	assert_bool(app.can_leave()).is_true()

func test_holding_without_a_fresh_press_doesnt_start_a_haul() -> void:
	var app := new_app()
	app.tick(STEP_SECONDS, true, false)  # Still holding the press that opened the app
	assert_int(app.screen).is_equal(TraceApp.Screen.READY)

func test_a_press_starts_the_haul_and_you_cant_leave_mid_haul() -> void:
	var app := new_app()
	app.tick(STEP_SECONDS, true, true)
	assert_int(app.screen).is_equal(TraceApp.Screen.HAULING)
	assert_bool(app.can_leave()).is_false()
	assert_str(app.dive.haul.phase).is_equal(HaulSim.LIVE)  # The same hold starts hauling

func test_a_finished_haul_shows_its_landing_and_tells_whoever_is_listening() -> void:
	var app := new_app()
	var heard: Array[Dictionary] = []
	app.landed.connect(func(landing: Dictionary) -> void: heard.append(landing))
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	surface(app)
	assert_int(app.screen).is_equal(TraceApp.Screen.LANDED)
	assert_bool(app.can_leave()).is_true()
	assert_int(heard.size()).is_equal(1)
	assert_dict(app.last_landing).is_equal(heard[0])

func test_pressing_on_from_the_last_landing_ends_the_night() -> void:
	var app := new_app(2)
	for haul_index in 2:
		app.tick(STEP_SECONDS, true, true)
		play_haul(app)
		surface(app)
		app.tick(STEP_SECONDS, true, true)  # Press on from the landing card
	assert_int(app.screen).is_equal(TraceApp.Screen.NIGHT_OVER)
	app.tick(STEP_SECONDS, true, true)
	assert_int(app.screen).is_equal(TraceApp.Screen.NIGHT_OVER)  # Nothing more tonight

func test_reopening_on_a_finished_dive_shows_the_night_over() -> void:
	var app := new_app(1)
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	assert_int(TraceApp.new(app.dive).screen).is_equal(TraceApp.Screen.NIGHT_OVER)

func test_a_landing_reads_with_redactions_blacked_out() -> void:
	var landing := {"record_id": "notice", "kind": "lore", "outcome": HaulSim.MESSY, "words": ["BELL"],
		"redacted": ["SLUICE"], "credits": 0, "lost": false}
	assert_str(TraceApp.landing_words_text(landing, POOL[1])).is_equal("BELL  " + TraceApp.REDACTED)
	var lost := {"record_id": "notice", "kind": "lore", "outcome": HaulSim.SNAP, "words": [], "redacted": [],
		"credits": 0, "lost": true}
	assert_str(TraceApp.landing_words_text(lost, POOL[1])).is_equal("")

func test_a_record_with_text_reads_in_full_with_its_redactions_blacked_out() -> void:
	var record := {"id": "log", "kind": "job", "title": "Filter log", "words": ["HELD", "PASSED"],
		"text": ["rule 7: outbound - HELD", "", "msg 4471 - PASSED"]}
	var landing := {"record_id": "log", "kind": "job", "outcome": HaulSim.MESSY, "words": ["PASSED"],
		"redacted": ["HELD"], "credits": 0, "lost": false}
	assert_array(TraceApp.landing_text_lines(landing, record)).is_equal(
		["rule 7: outbound - " + TraceApp.REDACTED, "msg 4471 - PASSED"])

func test_a_record_without_text_reads_as_its_title_and_words() -> void:
	var landing := {"record_id": "notice", "kind": "lore", "outcome": HaulSim.CLEAN, "words": ["BELL", "SLUICE"],
		"redacted": [], "credits": 0, "lost": false}
	assert_array(TraceApp.landing_text_lines(landing, POOL[1])).is_equal([String(POOL[1].title).to_upper(), "BELL  SLUICE"])

func test_every_site_has_a_pool_of_records() -> void:
	for site: String in WardBuilder.SPOTS:
		var pool := DiveSession.site_pool(site)
		assert_array(pool).override_failure_message(site).is_not_empty()
		for record: Dictionary in pool:
			assert_str(record.get("title", "")).override_failure_message(site).is_not_empty()
			assert_array(["job", "salvage", "lore", "junk"]).contains([record.kind])
			assert_array(HaulSim.profile_names()).contains([record.get("profile", DiveSession.DEFAULT_PROFILE)])

func test_mooring_for_the_night_sets_up_the_dive_and_sleeping_clears_it() -> void:
	GameState.reset()
	GameState.start_night("drain")
	assert_object(GameState.night_dive).is_not_null()
	assert_str(GameState.night_dive.site).is_equal("drain")
	assert_int(GameState.night_dive.hauls_left()).is_equal(GameState.HAULS_A_NIGHT)
	GameState.rest()
	assert_object(GameState.night_dive).is_null()

func test_a_landing_pays_its_salvage_and_is_remembered_for_the_site() -> void:
	GameState.reset()
	GameState.start_night("drain")
	var credits_before := GameState.credits
	var dive := GameState.night_dive
	dive.begin_haul()
	dive.haul.outcome = HaulSim.CLEAN
	dive.haul.phase = HaulSim.DONE
	var landing := dive.finish_haul()
	GameState.record_landing(landing)
	assert_int(GameState.credits).is_equal(credits_before + int(landing.credits))
	assert_dict(GameState.dive_found.drain).is_equal(dive.found)
	# The next night here starts from what's been found
	GameState.rest()
	GameState.start_night("drain")
	assert_dict(GameState.night_dive.found).is_equal(dive.found)
	GameState.reset()

func test_a_wrapped_status_line_is_taller_than_one_that_fits() -> void:
	var view := TraceView.new()
	var short_height := view.status_line_height("HAUL 1 OF 3")
	var long_height := view.status_line_height("Press A to start the winch. Hold A to haul, let go on amber. B: back to the terminal.")
	assert_float(long_height).is_greater(short_height * 1.5)
	view.free()

func test_a_landing_is_saved_at_once() -> void:
	GameState.reset()
	var scratch := "user://test_trace_landing_save.json"
	var real_path := GameState.save_file_path
	GameState.save_file_path = scratch
	GameState.start_night("drain")
	GameState.credits = 0
	GameState.record_landing({"record_id": "drain_pump_telemetry", "credits": 45})
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(scratch))
	assert_int(int(saved.credits)).is_equal(45)
	DirAccess.remove_absolute(scratch)
	GameState.save_file_path = real_path
	GameState.reset()

func test_what_a_site_has_given_up_is_kept_across_a_reload() -> void:
	GameState.reset()
	var scratch := "user://test_trace_found_save.json"
	var real_path := GameState.save_file_path
	GameState.save_file_path = scratch
	GameState.start_night("estuary")
	var dive := GameState.night_dive
	dive.begin_haul()
	dive.haul.outcome = HaulSim.CLEAN
	dive.haul.phase = HaulSim.DONE
	GameState.record_landing(dive.finish_haul())
	var found_before := GameState.dive_found.duplicate(true)
	GameState.load_from_disk()
	assert_dict(GameState.dive_found).is_equal(found_before)
	DirAccess.remove_absolute(scratch)
	GameState.save_file_path = real_path
	GameState.reset()

# --- What's on the line stays unknown until it's up ---

func test_the_trace_doesnt_name_the_catch_until_it_has_surfaced() -> void:
	var app := new_app(1)
	var view := view_of(app)
	app.tick(STEP_SECONDS, true, true)
	var title := String(app.dive.record_coming_up().title).to_upper()
	assert_str("\n".join(view.status_lines()).to_upper()).not_contains(title)
	play_haul(app)
	assert_int(app.screen).is_equal(TraceApp.Screen.SURFACING)
	assert_str("\n".join(view.status_lines()).to_upper()).not_contains(title)
	surface(app)
	assert_str("\n".join(view.status_lines()).to_upper()).contains(title)

func test_the_trace_reads_the_signal_from_how_the_record_pulls() -> void:
	var readings := {"skittish": "FAINT", "steady": "STEADY", "heavy": "DENSE", "snarled": "DENSE"}
	assert_array(readings.keys()).contains_exactly_in_any_order(HaulSim.profile_names())
	for profile: String in readings:
		assert_str(TraceApp.signal_reading({"profile": profile})).is_equal(readings[profile])
	assert_str(TraceApp.signal_reading({})).is_equal("STEADY")

func test_the_catch_is_kept_the_moment_it_surfaces() -> void:
	var app := new_app()
	var heard: Array[Dictionary] = []
	app.landed.connect(func(landing: Dictionary) -> void: heard.append(landing))
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	assert_int(app.screen).is_equal(TraceApp.Screen.SURFACING)
	assert_int(heard.size()).is_equal(1)

func test_a_press_cant_skip_the_reveal_or_leave_during_it() -> void:
	var app := new_app()
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	app.tick(STEP_SECONDS, true, true)
	assert_int(app.screen).is_equal(TraceApp.Screen.SURFACING)
	assert_bool(app.can_leave()).is_false()

func test_a_snapped_line_goes_straight_to_its_card_and_never_names_the_record() -> void:
	var app := new_app()
	app.tick(STEP_SECONDS, true, true)
	var title := String(app.dive.record_coming_up().title).to_upper()
	var steps := 0
	while app.screen == TraceApp.Screen.HAULING and steps < STEP_LIMIT:
		app.tick(STEP_SECONDS, true, false)
		steps += 1
	assert_str(app.last_landing.outcome).is_equal(HaulSim.SNAP)
	assert_int(app.screen).is_equal(TraceApp.Screen.LANDED)
	assert_str("\n".join(view_of(app).status_lines()).to_upper()).not_contains(title)

func test_the_landing_card_names_the_record_above_its_text() -> void:
	var record := {"id": "log", "kind": "job", "title": "Filter log", "words": [], "text": ["msg 4471"], "profile": "steady"}
	var app := TraceApp.new(DiveSession.new("drain", [record], {}, 1, "normal", HaulSim.ParkMiller.new(7)))
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	surface(app)
	var lines := view_of(app).status_lines()
	assert_str(lines[0]).is_equal("FILTER LOG")
	assert_array(lines).contains(["msg 4471", TraceView.OUTCOME_TEXT[app.last_landing.outcome]])

# --- What the haul sounds like ---

func test_the_catch_breaks_the_surface_with_a_splash() -> void:
	assert_str(TraceApp.cue_for(["hit", "land"], HaulSim.MESSY)).is_equal("land_splash")

func test_a_clean_record_is_revealed_with_the_data_chime() -> void:
	assert_str(TraceApp.cue_for(["reveal"], HaulSim.CLEAN)).is_equal("data_catch")

func test_a_messy_record_is_revealed_with_a_lower_chime() -> void:
	assert_str(TraceApp.cue_for(["reveal"], HaulSim.MESSY)).is_equal("data_messy")

func test_a_hit_on_the_line_clanks() -> void:
	assert_str(TraceApp.cue_for(["tell", "hit"], "")).is_equal("line_hit")

func test_a_snapped_line_cracks_even_on_the_tick_it_was_hit() -> void:
	assert_str(TraceApp.cue_for(["hit", "red", "snap"], HaulSim.SNAP)).is_equal("line_snap")

func test_a_quiet_tick_has_no_cue() -> void:
	assert_str(TraceApp.cue_for(["tell"], "")).is_empty()
	assert_str(TraceApp.cue_for([], "")).is_empty()

# --- The rig: what the haul tells the winch on the stern to do (the rules don't change) ---

func test_the_rig_hears_each_hit_with_its_size_and_the_load_as_it_builds() -> void:
	var app := new_app()
	var hits: Array = []
	var loads: Array = []
	app.rig_hit.connect(func(size: float) -> void: hits.append(size))
	app.rig_load.connect(func(value: float) -> void: loads.append(value))
	app.tick(STEP_SECONDS, true, true)
	var steps := 0
	while hits.is_empty() and app.screen == TraceApp.Screen.HAULING and steps < STEP_LIMIT:
		app.tick(STEP_SECONDS, true, false)  # Hauling straight through the tells: a hit lands
		steps += 1
	assert_array(hits).is_not_empty()
	assert_float(hits[0]).is_equal(app.dive.haul.hit_size / 100.0)
	assert_int(loads.size()).is_equal(steps + 1)
	assert_float(loads[-1]).is_equal(app.dive.haul.line_load / 100.0)

func test_the_rig_hears_how_the_haul_ended() -> void:
	var app := new_app()
	var ends: Array = []
	app.rig_landed.connect(func(kind: String) -> void: ends.append(kind))
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	assert_array(ends).is_equal([app.last_landing.outcome])
