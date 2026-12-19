extends GdUnitTestSuite
# The haul rules are a port of Deadcast's HaulSim, whose tuning source is the HTML prototype's haul-sim.js.
# tests/fixtures/haul_golden.json was produced by that JS with the same seeded Park-Miller generator and the
# same bots, so these golden runs prove the port plays every haul exactly as the prototype does.

const GOLDEN_PATH := "res://tests/fixtures/haul_golden.json"
const STEP_SECONDS := 1.0 / 60.0
const STEP_LIMIT := 3600

var golden: Dictionary
# Each case's time, peak load and depth exactly as the JS wrote them, in case order. Godot 4.7's text-to-float
# can land one unit in the last place off for 17-digit literals, so parsing the fixture can't prove exact
# parity. Its float-to-text gives the shortest form that round-trips, as JS does, so the tests compare text.
var float_literals: Array[Dictionary] = []


func before() -> void:
	var fixture_text := FileAccess.get_file_as_string(GOLDEN_PATH)
	golden = JSON.parse_string(fixture_text)
	var float_field := RegEx.create_from_string("\"(t|peak|depth)\": (-?[0-9][0-9.eE+-]*)")
	var current: Dictionary = {}
	for found in float_field.search_all(fixture_text):
		current[found.get_string(1)] = found.get_string(2)
		if current.size() == 3:
			float_literals.append(current)
			current = {}


# The text JS's JSON.stringify would give for this float: shortest round-trip form, with no ".0" on whole numbers.
func as_js_text(value: float) -> String:
	var text := var_to_str(value)
	if text.ends_with(".0"):
		text = text.left(text.length() - 2)
	return text


func steady_dials() -> Dictionary:
	return {"weight": 1.0, "slip": 1.0, "tempo": 1.0, "erratic": false}


func dials_from_case(golden_case: Dictionary) -> Dictionary:
	var case_dials: Dictionary = golden_case.dials
	return {
		"weight": float(case_dials.weight),
		"slip": float(case_dials.slip),
		"tempo": float(case_dials.tempo),
		"erratic": bool(case_dials.erratic),
	}


func policy_named(policy_name: String) -> Callable:
	match policy_name:
		"prompt":
			return HaulSim.prompt_play
		"expert":
			return HaulSim.expert_play
	return func(_haul: HaulSim, _memory: Dictionary) -> bool: return true


# Plays one golden case to the end and counts every event the haul reported.
func play_case(golden_case: Dictionary) -> Dictionary:
	var random := HaulSim.ParkMiller.new(int(golden_case.seed))
	var haul := HaulSim.new(dials_from_case(golden_case), golden_case.difficulty, random)
	var policy := policy_named(golden_case.policy)
	var memory := {}
	var event_counts := {}
	var steps := 0
	while haul.phase != HaulSim.DONE and steps < STEP_LIMIT:
		var holding: bool = policy.call(haul, memory)
		for event_name in haul.step(STEP_SECONDS, holding):
			event_counts[event_name] = event_counts.get(event_name, 0) + 1
		steps += 1
	return {"haul": haul, "steps": steps, "events": event_counts}


func case_label(golden_case: Dictionary) -> String:
	return "%s/%s/%s" % [golden_case.profile, golden_case.difficulty, golden_case.policy]


func test_every_golden_run_matches_the_prototype_exactly() -> void:
	assert_int(golden.cases.size()).is_equal(36)
	assert_int(float_literals.size()).is_equal(36)
	for case_index: int in golden.cases.size():
		var golden_case: Dictionary = golden.cases[case_index]
		var literals: Dictionary = float_literals[case_index]
		var label := case_label(golden_case)
		var result := play_case(golden_case)
		var haul: HaulSim = result.haul
		assert_str(haul.outcome).override_failure_message(label + " outcome").is_equal(golden_case.outcome)
		assert_int(result.steps).override_failure_message(label + " steps").is_equal(int(golden_case.steps))
		assert_int(haul.hits).override_failure_message(label + " hits").is_equal(int(golden_case.hits))
		assert_int(haul.absorbed).override_failure_message(label + " absorbed").is_equal(int(golden_case.absorbed))
		# Exact to the last bit, not a tolerance: the port does the same float sums in the same order as the JS
		assert_str(as_js_text(haul.elapsed)).override_failure_message(label + " time").is_equal(literals.t)
		assert_str(as_js_text(haul.peak_load)).override_failure_message(label + " peak load").is_equal(literals.peak)
		assert_str(as_js_text(haul.depth)).override_failure_message(label + " depth").is_equal(literals.depth)
		var expected_events: Dictionary = golden_case.events
		assert_int(result.events.size()).override_failure_message(label + " kinds of event").is_equal(expected_events.size())
		for event_name: String in expected_events:
			assert_int(result.events.get(event_name, 0)) \
				.override_failure_message("%s '%s' events" % [label, event_name]) \
				.is_equal(int(expected_events[event_name]))


func test_par_matches_the_prototype() -> void:
	for key: String in golden.par:
		var parts: PackedStringArray = key.split("/")
		var dials := HaulSim.profile(parts[0])
		assert_float(HaulSim.par(dials, parts[1])).override_failure_message(key + " par").is_equal(float(golden.par[key]))


func test_the_profiles_in_the_json_are_the_ones_the_golden_runs_used() -> void:
	for golden_case: Dictionary in golden.cases:
		assert_dict(HaulSim.profile(golden_case.profile)).override_failure_message(case_label(golden_case)) \
			.is_equal(dials_from_case(golden_case))


func test_every_profile_sets_all_four_dials() -> void:
	assert_array(HaulSim.profile_names()).contains_exactly(["steady", "skittish", "heavy", "snarled"])
	for profile_name: String in HaulSim.profile_names():
		var dials := HaulSim.profile(profile_name)
		assert_array(dials.keys()).contains_exactly_in_any_order(["weight", "slip", "tempo", "erratic"])


func test_holding_the_whole_way_never_lands_clean() -> void:
	for golden_case: Dictionary in golden.cases:
		if golden_case.policy == "hold":
			var haul: HaulSim = play_case(golden_case).haul
			assert_str(haul.outcome).override_failure_message(case_label(golden_case)).is_not_equal(HaulSim.CLEAN)


func test_nothing_happens_until_you_haul() -> void:
	var haul := HaulSim.new(steady_dials(), "normal")
	for frame in 120:
		assert_array(haul.step(STEP_SECONDS, false)).is_empty()
	assert_str(haul.phase).is_equal(HaulSim.READY)
	assert_float(haul.elapsed).is_equal(0.0)
	assert_str(haul.step(STEP_SECONDS, true)[0]).is_equal("start")
	assert_str(haul.phase).is_equal(HaulSim.LIVE)


func test_a_hit_alone_never_snaps_the_line() -> void:
	var haul := HaulSim.new(steady_dials(), "hard")
	haul.step(STEP_SECONDS, true)
	haul.line_load = 98.0
	haul.next_hit = haul.elapsed + STEP_SECONDS / 2.0
	var events := haul.step(STEP_SECONDS, true)
	assert_array(events).contains(["hit"])
	assert_float(haul.line_load).override_failure_message("hits cap at 99").is_equal(99.0)
	assert_str(haul.phase).is_not_equal(HaulSim.DONE)


func test_letting_go_in_the_red_saves_the_line() -> void:
	var slow_dials := steady_dials()
	slow_dials.tempo = 0.4
	var haul := HaulSim.new(slow_dials, "normal")
	haul.step(STEP_SECONDS, true)
	haul.line_load = 95.0
	for frame in int(haul.grace / STEP_SECONDS) - 2:
		haul.step(STEP_SECONDS, true)
	assert_str(haul.phase).override_failure_message("still inside grace").is_equal(HaulSim.LIVE)
	for frame in 30:
		haul.step(STEP_SECONDS, false)
	assert_float(haul.strain).override_failure_message("strain recovers once you let go").is_equal(0.0)
	assert_str(haul.phase).is_equal(HaulSim.LIVE)


func test_hauling_on_in_the_red_snaps_the_line() -> void:
	var slow_dials := steady_dials()
	slow_dials.tempo = 0.4
	var haul := HaulSim.new(slow_dials, "normal")
	haul.step(STEP_SECONDS, true)
	haul.line_load = 95.0
	var events: Array[String] = []
	for frame in int(haul.grace / STEP_SECONDS) + 5:
		events.append_array(haul.step(STEP_SECONDS, true))
	assert_array(events).contains(["red", "snap"])
	assert_str(haul.outcome).is_equal(HaulSim.SNAP)
