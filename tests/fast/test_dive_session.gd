extends GdUnitTestSuite
# One night's dive at one site, played headless: the hauls driven by HaulSim's simulated players

const STEP_SECONDS := 1.0 / 30.0
const STEP_LIMIT := 30 * 120

# A site's pool, made up for the tests: one job record, salvage, lore and junk
const POOL := [
	{"id": "letter", "kind": "job", "words": ["MIRA", "FLOODGATE OPS", "YUKI", "PIER 4"], "profile": "steady"},
	{"id": "ledger", "kind": "salvage", "words": [], "credits": 40, "profile": "heavy"},
	{"id": "notice", "kind": "lore", "words": ["BELL", "SLUICE"], "profile": "skittish"},
	{"id": "block", "kind": "junk", "words": [], "profile": "snarled"},
]

func new_dive(seed_value := 7, found: Dictionary = {}) -> DiveSession:
	return DiveSession.new("drain", POOL, found, 3, "normal", HaulSim.ParkMiller.new(seed_value))

# Plays the haul under way to its end with a simulated player
func play_haul(dive: DiveSession, policy: Callable) -> void:
	var memory := {}
	var steps := 0
	while dive.haul.phase != HaulSim.DONE and steps < STEP_LIMIT:
		dive.haul.step(STEP_SECONDS, policy.call(dive.haul, memory))
		steps += 1

func play_night(dive: DiveSession, policy: Callable) -> Array[Dictionary]:
	var landed: Array[Dictionary] = []
	while not dive.is_over():
		dive.begin_haul()
		play_haul(dive, policy)
		landed.append(dive.finish_haul())
	return landed

func test_a_night_is_as_many_hauls_as_it_was_given() -> void:
	var dive := new_dive()
	var landed := play_night(dive, HaulSim.expert_play)
	assert_int(landed.size()).is_equal(3)
	assert_int(dive.hauls_left()).is_equal(0)
	assert_int(dive.step).is_equal(DiveSession.Step.OVER)

func test_steps_go_before_haul_hauling_after_haul() -> void:
	var dive := new_dive()
	assert_int(dive.step).is_equal(DiveSession.Step.BEFORE_HAUL)
	dive.begin_haul()
	assert_int(dive.step).is_equal(DiveSession.Step.HAULING)
	assert_object(dive.haul).is_not_null()
	play_haul(dive, HaulSim.expert_play)
	dive.finish_haul()
	assert_int(dive.step).is_equal(DiveSession.Step.BEFORE_HAUL)

func test_the_haul_takes_its_dials_from_the_record_coming_up() -> void:
	var dive := new_dive()
	dive.begin_haul()
	assert_dict(dive.haul.dials).is_equal(HaulSim.profile(dive.record_coming_up().profile))

func snap_the_haul(dive: DiveSession) -> void:
	dive.haul.outcome = HaulSim.SNAP
	dive.haul.phase = HaulSim.DONE

func test_the_pity_rule_lands_the_unfound_job_record_by_the_second_haul() -> void:
	for seed_value in range(1, 60):
		var dive := new_dive(seed_value)
		for haul_index in 2:
			dive.begin_haul()
			play_haul(dive, HaulSim.expert_play)
			dive.finish_haul()
		var job_landed := dive.landings.any(func(landing: Dictionary) -> bool: return landing.kind == "job" and not landing.lost)
		var job_snapped := dive.landings.any(func(landing: Dictionary) -> bool: return landing.kind == "job" and landing.lost)
		assert_bool(job_landed or job_snapped).override_failure_message("seed %d" % seed_value).is_true()

func test_a_snapped_job_record_keeps_the_pity_rule_working() -> void:
	for seed_value in range(1, 40):
		var dive := new_dive(seed_value)
		dive.begin_haul()
		snap_the_haul(dive)  # Whatever came up first is lost
		dive.finish_haul()
		dive.begin_haul()
		assert_str(dive.record_coming_up().kind).override_failure_message("seed %d" % seed_value).is_equal("job")

func test_an_emptied_site_brings_up_static_that_isnt_kept_as_a_record() -> void:
	var everything_found := {"letter": [], "ledger": [], "notice": [], "block": []}
	var dive := new_dive(4, everything_found)
	dive.begin_haul()
	assert_str(dive.record_coming_up().id).is_equal(DiveSession.STATIC.id)
	play_haul(dive, HaulSim.expert_play)
	dive.finish_haul()
	assert_bool(dive.found.has(DiveSession.STATIC.id)).is_false()

func test_a_messy_haul_never_hides_words_already_revealed() -> void:
	for seed_value in range(1, 30):
		var dive := new_dive(seed_value, {"letter": ["YUKI"], "ledger": [], "notice": [], "block": []})  # Only YUKI unknown
		dive.begin_haul()
		dive.haul.outcome = HaulSim.MESSY
		dive.haul.phase = HaulSim.DONE
		var landing := dive.finish_haul()
		# Only YUKI can still be hidden; this haul may happen to reveal it too
		for word: String in landing.redacted:
			assert_str(word).override_failure_message("seed %d" % seed_value).is_equal("YUKI")
		assert_array(landing.words).contains(["MIRA", "FLOODGATE OPS", "PIER 4"])
		assert_int(landing.words.size() + landing.redacted.size()).is_equal(4)

func test_a_clean_haul_lands_the_whole_record() -> void:
	var landing := DiveSession.landing_for(POOL[0], HaulSim.CLEAN, HaulSim.ParkMiller.new(3))
	assert_array(landing.words).is_equal(POOL[0].words)
	assert_array(landing.redacted).is_empty()
	assert_bool(landing.lost).is_false()

func test_a_messy_haul_redacts_half_the_underlined_words_rounded_up() -> void:
	var landing := DiveSession.landing_for(POOL[0], HaulSim.MESSY, HaulSim.ParkMiller.new(3))
	assert_int(landing.redacted.size()).is_equal(2)
	assert_int(landing.words.size()).is_equal(2)
	for word: String in landing.redacted:
		assert_array(POOL[0].words).contains([word])
		assert_array(landing.words).not_contains([word])

func test_a_snapped_line_costs_the_catch_never_the_night() -> void:
	var dive := new_dive()
	dive.begin_haul()
	dive.haul.outcome = HaulSim.SNAP
	dive.haul.phase = HaulSim.DONE
	var landing := dive.finish_haul()
	assert_bool(landing.lost).is_true()
	assert_array(landing.words).is_empty()
	assert_int(dive.hauls_left()).is_equal(2)  # The night goes on

func test_salvage_pays_its_credits_only_when_it_lands() -> void:
	assert_int(DiveSession.landing_for(POOL[1], HaulSim.CLEAN, HaulSim.ParkMiller.new(1)).credits).is_equal(40)
	assert_int(DiveSession.landing_for(POOL[1], HaulSim.SNAP, HaulSim.ParkMiller.new(1)).credits).is_equal(0)

func test_a_record_already_landed_whole_doesnt_come_up_again() -> void:
	var dive := new_dive(5, {"letter": [], "notice": []})  # Found whole on an earlier night
	for haul_index in 3:
		dive.begin_haul()
		assert_str(dive.record_coming_up().id).is_not_equal("letter")
		assert_str(dive.record_coming_up().id).is_not_equal("notice")
		play_haul(dive, HaulSim.expert_play)
		dive.finish_haul()

func test_a_job_record_landed_messy_still_counts_as_unfound() -> void:
	assert_bool(new_dive(9, {"letter": ["YUKI", "PIER 4"]}).unfound_job_record_waiting()).is_true()
	assert_bool(new_dive(9, {"letter": []}).unfound_job_record_waiting()).is_false()

func test_a_clean_haul_of_a_messy_record_reveals_the_rest() -> void:
	var found := {"letter": ["YUKI", "PIER 4"]}
	DiveSession.merge_landing(found, {"record_id": "letter", "outcome": HaulSim.CLEAN, "redacted": []})
	assert_array(found.letter).is_empty()

func test_a_second_messy_haul_only_keeps_words_redacted_both_times() -> void:
	var found := {"letter": ["YUKI", "PIER 4"]}
	DiveSession.merge_landing(found, {"record_id": "letter", "outcome": HaulSim.MESSY, "redacted": ["PIER 4", "MIRA"]})
	assert_array(found.letter).is_equal(["PIER 4"])

func test_beginning_a_haul_while_one_is_under_way_does_nothing() -> void:
	var dive := new_dive()
	dive.begin_haul()
	var first_haul := dive.haul
	dive.begin_haul()
	assert_object(dive.haul).is_same(first_haul)

func test_landings_are_kept_for_the_night_and_what_is_still_redacted_per_record() -> void:
	var dive := new_dive(11)
	play_night(dive, HaulSim.prompt_play)
	assert_int(dive.landings.size()).is_equal(3)
	for record_id: String in dive.found:
		var still_redacted: Array = dive.found[record_id]
		for word: String in still_redacted:
			var record: Dictionary = POOL.filter(func(entry: Dictionary) -> bool: return entry.id == record_id)[0]
			assert_array(record.words).contains([word])

func test_an_expert_night_lands_clean_more_often_than_a_hold_and_hope_night() -> void:
	var expert_clean := 0
	var hold_clean := 0
	for seed_value in range(1, 30):
		for landing in play_night(new_dive(seed_value), HaulSim.expert_play):
			expert_clean += 1 if landing.outcome == HaulSim.CLEAN else 0
		for landing: Dictionary in play_night(new_dive(seed_value), func(_haul: HaulSim, _memory: Dictionary) -> bool: return true):
			hold_clean += 1 if landing.outcome == HaulSim.CLEAN else 0
	assert_int(expert_clean).is_greater(hold_clean)

# The first-haul record (job 1's letter) and the wider pity rule

const TWO_JOB_POOL := [
	{"id": "opening", "kind": "job", "words": ["SLUICE", "KOI"], "profile": "steady", "first_haul": true, "always_clean": true},
	{"id": "log", "kind": "job", "words": ["HELD", "PASSED"], "profile": "steady"},
	{"id": "ledger", "kind": "salvage", "words": [], "credits": 40, "profile": "heavy"},
	{"id": "notice", "kind": "lore", "words": ["BELL"], "profile": "skittish"},
	{"id": "block", "kind": "junk", "words": [], "profile": "snarled"},
]

func force_haul(dive: DiveSession, outcome: String) -> Dictionary:
	dive.begin_haul()
	dive.haul.outcome = outcome
	dive.haul.phase = HaulSim.DONE
	return dive.finish_haul()

func test_a_first_haul_record_comes_up_first_and_lands_clean_even_when_messy() -> void:
	for seed_value in range(1, 30):
		var dive := DiveSession.new("drain", TWO_JOB_POOL, {}, 3, "normal", HaulSim.ParkMiller.new(seed_value))
		var landing := force_haul(dive, HaulSim.MESSY)
		assert_str(landing.record_id).is_equal("opening")
		assert_str(landing.outcome).is_equal(HaulSim.CLEAN)
		assert_array(landing.redacted).is_empty()

func test_a_snapped_first_haul_record_comes_up_again_next() -> void:
	var dive := DiveSession.new("drain", TWO_JOB_POOL, {}, 3, "normal", HaulSim.ParkMiller.new(3))
	force_haul(dive, HaulSim.SNAP)
	assert_str(force_haul(dive, HaulSim.CLEAN).record_id).is_equal("opening")

func test_from_the_second_haul_every_unfound_job_record_comes_up_before_anything_else() -> void:
	for seed_value in range(1, 30):
		var dive := DiveSession.new("drain", TWO_JOB_POOL, {}, 3, "normal", HaulSim.ParkMiller.new(seed_value))
		force_haul(dive, HaulSim.CLEAN)  # The opening record
		assert_str(force_haul(dive, HaulSim.CLEAN).record_id).override_failure_message("seed %d" % seed_value).is_equal("log")
