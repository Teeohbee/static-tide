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
	app.landed.connect(func(landing: Dictionary): heard.append(landing))
	app.tick(STEP_SECONDS, true, true)
	play_haul(app)
	assert_int(app.screen).is_equal(TraceApp.Screen.LANDED)
	assert_bool(app.can_leave()).is_true()
	assert_int(heard.size()).is_equal(1)
	assert_dict(app.last_landing).is_equal(heard[0])

func test_pressing_on_from_the_last_landing_ends_the_night() -> void:
	var app := new_app(2)
	for haul_index in 2:
		app.tick(STEP_SECONDS, true, true)
		play_haul(app)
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

func test_every_site_has_a_pool_of_records() -> void:
	for site in WardBuilder.SPOTS:
		var pool := DiveSession.site_pool(site)
		assert_array(pool).override_failure_message(site).is_not_empty()
		for record in pool:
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
