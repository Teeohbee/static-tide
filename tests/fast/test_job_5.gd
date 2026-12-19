extends JobSuite
# Job 5, act of nature (2026-12-14-spec-job-5-act-of-nature.md): once jobs 3 and 4 are told, Marta rings with a job
# of her own. Before she was a fixer she adjusted Axiom's Saltlight flood claims: eight hundred, every one denied as
# an act of nature, on an incident report written the day before the surge. Its records lie deep: the Floodgate's
# records room and the Drain's post office need Hex's geared winch.

const ANSWERS := ["MARTA", "DENIED", "ACT OF NATURE", "03-13"]
const DEEP_RECORDS := ["job5_incident_report", "job5_claims_batch"]


func before_test() -> void:
	super.before_test()
	seed(19)


func test_job_5s_records_stay_off_the_floor_until_it_is_offered() -> void:
	GameState.upgrades["winch"] = 1
	assert_array(pool_ids("floodgate")).not_contains(["job5_incident_report", "job5_align_memo"])
	GameState.offer_job("job_5")
	assert_array(pool_ids("floodgate")).contains(["job5_incident_report", "job5_align_memo"])
	assert_array(pool_ids("drain")).contains(["job5_claims_batch"])


func test_marta_rings_with_her_own_job_once_jobs_3_and_4_are_told() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append_array(["marta_hello", "marta_job_2", "marta_job_3", "marta_job_4"])
	mark_told(["job_1", "job_2", "job_3"])
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	mark_told(["job_4"])
	assert_str(answer_the_call(director).id).is_equal("marta_job_5")
	assert_str(JobBook.state(GameState.jobs, "job_5")).is_equal(JobBook.OPEN)


func test_the_hand_winch_cant_reach_marta_s_claims() -> void:
	GameState.offer_job("job_5")
	GameState.start_night("drain")
	var tonight: Array = GameState.night_dive.pool.map(func(record: Dictionary) -> String: return record.id)
	assert_array(tonight).not_contains(DEEP_RECORDS)
	GameState.upgrades["winch"] = 1
	GameState.start_night("drain")
	tonight = GameState.night_dive.pool.map(func(record: Dictionary) -> String: return record.id)
	assert_array(tonight).contains(["job5_claims_batch"])


func test_job_5_plays_from_the_floodgate_and_the_drain_with_the_geared_winch() -> void:
	mark_told(["job_1", "job_2", "job_3", "job_4"])
	GameState.upgrades["winch"] = 1
	GameState.offer_job("job_5")
	dive_until_found("job_5", "floodgate", ["job5_incident_report", "job5_align_memo"])
	dive_until_found("job_5", "drain", ["job5_claims_batch"])
	solve("job_5", ANSWERS)
	assert_int(tell("job_5")).is_equal(int(JobBook.load_job("job_5").pay))
	assert_bool(GameState.flag("job_5_told")).is_true()


func test_the_finale_waits_for_job_5_to_be_told() -> void:
	mark_the_finales_other_jobs_told("job_5")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	mark_told(["job_5"])
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])
