extends JobSuite
# Job 2, the prize nobody believed (2026-12-13-spec-plot-outline.md): Marta rings with it the day after her hello,
# its records wait off the floor until then, and it plays from the arcade and the drain to Sefa hearing his dad won.

const ANSWERS := ["TAVITA", "KESTREL", "CUT", "AXIOM OPS"]


func before_test() -> void:
	super.before_test()
	seed(7)


func test_job_2s_records_stay_off_the_floor_until_marta_offers_it() -> void:
	assert_array(pool_ids("arcade")).not_contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).not_contains(["job2_power_log"])
	GameState.offer_job("job_2")
	assert_array(pool_ids("arcade")).contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).contains(["job2_power_log"])


func test_marta_rings_with_job_2_the_day_after_her_hello() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	mark_told(["job_1"])
	assert_str(answer_the_call(director).id).is_equal("marta_hello")
	assert_str(JobBook.state(GameState.jobs, "job_2")).is_equal(JobBook.NOT_OFFERED)
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()  # "i'll ring when there is": not today
	GameState.day += 1
	assert_str(answer_the_call(director).id).is_equal("marta_job_2")
	assert_str(JobBook.state(GameState.jobs, "job_2")).is_equal(JobBook.OPEN)
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()


func test_job_2_plays_from_the_arcade_and_the_drain_to_sefa() -> void:
	mark_told(["job_1"])
	GameState.offer_job("job_2")
	dive_until_found("job_2", "arcade", ["job2_score_log", "job2_prize_ledger"])
	dive_until_found("job_2", "drain", ["job2_power_log"])
	assert_str(Story.passerby("regular")[0].text).not_contains("framed")
	solve("job_2", ANSWERS)
	assert_int(tell("job_2")).is_equal(int(JobBook.load_job("job_2").pay))
	assert_str(Story.passerby("regular")[0].text).contains("framed")


func test_once_job_2_is_told_its_leftover_records_leave_the_floor() -> void:
	# It can be solved without the score log (KESTREL is on the ledger too); an unfound leftover mustn't hog the pity rule
	GameState.offer_job("job_2")
	JobBook.close_job(GameState.jobs, "job_2")
	assert_array(pool_ids("arcade")).not_contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).not_contains(["job2_power_log"])


func test_the_finale_waits_for_job_2_to_be_told() -> void:
	mark_the_finales_other_jobs_told("job_2")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	mark_told(["job_2"])
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])
