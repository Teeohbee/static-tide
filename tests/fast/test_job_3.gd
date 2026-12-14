extends JobSuite
# Job 3, the gauge reader (2026-12-14-spec-job-3-gauge.md): once job 2 is told Marta rings for Ines, whose husband
# Joon read the floodgate's gauge. His SEVERE reading went up the line four hours early; Floodgate Ops told him to
# stand down. Records at the Floodgate's gauge house and a buoy the surge carried into the Canal.

const ANSWERS := ["JOON", "SEVERE", "FLOODGATE OPS", "STAND DOWN"]


func before_test() -> void:
	super.before_test()
	seed(13)


func test_job_3s_records_stay_off_the_floor_until_it_is_offered() -> void:
	assert_array(pool_ids("floodgate")).not_contains(["job3_gauge_sheet", "job3_ops_reply"])
	assert_array(pool_ids("canal")).not_contains(["job3_buoy_card"])
	GameState.offer_job("job_3")
	assert_array(pool_ids("floodgate")).contains(["job3_gauge_sheet", "job3_ops_reply"])
	assert_array(pool_ids("canal")).contains(["job3_buoy_card"])


func test_marta_rings_for_ines_once_job_2_is_told() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append_array(["marta_hello", "marta_job_2"])
	mark_told(["job_1"])
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	mark_told(["job_2"])
	assert_str(answer_the_call(director).id).is_equal("marta_job_3")
	assert_str(JobBook.state(GameState.jobs, "job_3")).is_equal(JobBook.OPEN)


func test_job_3_plays_from_the_floodgate_and_the_canal_to_ines() -> void:
	mark_told(["job_1", "job_2"])
	GameState.offer_job("job_3")
	dive_until_found("job_3", "floodgate", ["job3_gauge_sheet", "job3_ops_reply"])
	dive_until_found("job_3", "canal", ["job3_buoy_card"])
	assert_str(Story.passerby("watcher")[0].text).not_contains("Joon")
	solve("job_3", ANSWERS)
	assert_int(tell("job_3")).is_equal(int(JobBook.load_job("job_3").pay))
	assert_str(Story.passerby("watcher")[0].text).contains("Joon saw it coming")


func test_the_finale_waits_for_job_3_to_be_told() -> void:
	mark_the_finales_other_jobs_told("job_3")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	mark_told(["job_3"])
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])
