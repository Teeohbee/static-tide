extends JobSuite
# Job 6, the voice on the tide line (2026-12-14-spec-job-6-tide-line.md): the day after Marta rings with her own job she
# rings for Old Bo, who listens every night to MARIANA reading the tides on a station that closed in the flood. The
# recordings are real; the transmitter at the estuary light runs on the seawall's reserve, routed by TIDEWARDEN.
# Records at the Arcade's old radio booth and the Estuary light, which needs the twin ion drives. It runs alongside
# job 5, and it's the last job the finale waits for.

const ANSWERS := ["MARIANA", "RESERVE", "TIDEWARDEN"]


func before_test() -> void:
	super.before_test()
	seed(23)


func test_job_6s_records_stay_off_the_floor_until_it_is_offered() -> void:
	assert_array(pool_ids("arcade")).not_contains(["job6_talent_contract"])
	assert_array(pool_ids("estuary")).not_contains(["job6_transmitter_log", "job6_tide_table"])
	GameState.offer_job("job_6")
	assert_array(pool_ids("arcade")).contains(["job6_talent_contract"])
	assert_array(pool_ids("estuary")).contains(["job6_transmitter_log", "job6_tide_table"])


func test_marta_rings_for_bo_the_day_after_her_own_job() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append_array(["marta_hello", "marta_job_2", "marta_job_3", "marta_job_4"])
	mark_told(["job_1", "job_2", "job_3", "job_4"])
	assert_str(answer_the_call(director).id).is_equal("marta_job_5")
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	GameState.day += 1
	assert_str(answer_the_call(director).id).is_equal("marta_job_6")
	assert_str(JobBook.state(GameState.jobs, "job_5")).is_equal(JobBook.OPEN)  # Jobs 5 and 6 overlap
	assert_str(JobBook.state(GameState.jobs, "job_6")).is_equal(JobBook.OPEN)


func test_the_estuary_light_needs_the_twin_ion_drives() -> void:
	assert_bool(Upgrades.can_moor_at({"engine": 1}, "estuary")).is_false()
	assert_bool(Upgrades.can_moor_at({"engine": 2}, "estuary")).is_true()


func test_job_6_plays_from_the_arcade_and_the_estuary_to_bo() -> void:
	mark_told(["job_1", "job_2", "job_3", "job_4"])
	GameState.offer_job("job_6")
	dive_until_found("job_6", "arcade", ["job6_talent_contract"])
	dive_until_found("job_6", "estuary", ["job6_transmitter_log", "job6_tide_table"])
	assert_str(Story.passerby("bo")[0].text).not_contains("Mariana")
	solve("job_6", ANSWERS)
	assert_int(tell("job_6")).is_equal(int(JobBook.load_job("job_6").pay))
	assert_str(Story.passerby("bo")[0].text).contains("Mariana")


func test_solace_7_answers_on_sunken_servers_as_lore() -> void:
	var lore := []
	for site: String in ["arcade", "drain"]:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.kind == "lore" and "SOLACE-7" in record.words:
				lore.append(record.id)
	assert_int(lore.size()).is_equal(2)


func test_the_finale_waits_for_job_6_to_be_told() -> void:
	mark_the_finales_other_jobs_told("job_6")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	mark_told(["job_6"])
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])


func test_the_finales_board_offers_mariana_and_solace_7_as_wrong_keepers() -> void:
	var board_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/boards/job_7.json"))
	var keeper_decoys := []
	for line: Dictionary in board_data.lines:
		for blank: Dictionary in line.blanks:
			if blank.answer == "TIDEWARDEN":
				keeper_decoys = blank.decoys
	assert_array(keeper_decoys).contains(["MARIANA", "SOLACE-7"])
