extends JobSuite
# Job 4, flowers for the shrine (2026-12-14-spec-job-4-flowers.md): the day after Marta rings for Ines she rings for
# Pell, who has carried flowers to the drowned shrine every 03-14 for six years and wants to know who sends them.
# Aurel Venn, the night supervisor at Floodgate Ops who passed the order for an operator down. Records at the
# Market's courier dispatch and the Canal's shrine. It runs alongside job 3.

const ANSWERS := ["VENN", "FLOODGATE OPS", "OPERATOR", "BELL"]


func before_test() -> void:
	super.before_test()
	seed(17)


func test_job_4s_records_stay_off_the_floor_until_it_is_offered() -> void:
	assert_array(pool_ids("market")).not_contains(["job4_standing_order", "job4_shift_log"])
	assert_array(pool_ids("canal")).not_contains(["job4_shrine_card"])
	GameState.offer_job("job_4")
	assert_array(pool_ids("market")).contains(["job4_standing_order", "job4_shift_log"])
	assert_array(pool_ids("canal")).contains(["job4_shrine_card"])


func test_marta_rings_for_pell_the_day_after_she_rings_for_ines() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append_array(["marta_hello", "marta_job_2"])
	mark_told(["job_1", "job_2"])
	assert_str(answer_the_call(director).id).is_equal("marta_job_3")
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	GameState.day += 1
	assert_str(answer_the_call(director).id).is_equal("marta_job_4")
	assert_str(JobBook.state(GameState.jobs, "job_3")).is_equal(JobBook.OPEN)  # Both open at once: jobs 3 and 4 overlap
	assert_str(JobBook.state(GameState.jobs, "job_4")).is_equal(JobBook.OPEN)


func test_job_4_plays_from_the_market_and_the_canal_to_pell() -> void:
	mark_told(["job_1", "job_2"])
	GameState.offer_job("job_4")
	dive_until_found("job_4", "market", ["job4_standing_order", "job4_shift_log"])
	dive_until_found("job_4", "canal", ["job4_shrine_card"])
	assert_str(Story.passerby("courier")[0].text).not_contains("note back")
	solve("job_4", ANSWERS)
	assert_int(tell("job_4")).is_equal(int(JobBook.load_job("job_4").pay))
	assert_str(Story.passerby("courier")[0].text).contains("note back")


func test_the_finale_waits_for_job_4_to_be_told() -> void:
	mark_the_finales_other_jobs_told("job_4")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	mark_told(["job_4"])
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])
