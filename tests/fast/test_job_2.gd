extends GameSuite
# Job 2, the prize nobody believed (2026-12-13-spec-plot-outline.md): Marta rings with it once job 1 is told, its
# records wait off the floor until then, and it plays from the arcade and the drain to Sefa hearing his dad won.

const ANSWERS := ["TAVITA", "KESTREL", "CUT", "AXIOM OPS"]
const JOB_2_RECORDS := ["job2_score_log", "job2_prize_ledger", "job2_power_log"]


func before_test() -> void:
	super.before_test()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)
	seed(7)


func tell_job_1() -> void:
	JobBook.close_job(GameState.jobs, "job_1")
	GameState.flags["job_1_told"] = true


func pool_ids(site: String) -> Array:
	return JobBook.pool_in_play(DiveSession.site_pool(site), GameState.jobs).map(func(record): return record.id)


# Every haul at a site, forced clean
func dive_a_night(site: String) -> void:
	GameState.start_night(site)
	while not GameState.night_dive.is_over():
		GameState.night_dive.begin_haul()
		GameState.night_dive.haul.outcome = HaulSim.CLEAN
		GameState.night_dive.haul.phase = HaulSim.DONE
		GameState.record_landing(GameState.night_dive.finish_haul())
	GameState.night_site = ""
	GameState.night_dive = null


func records_found() -> Array[String]:
	return JobBook.records_found(JobBook.load_job("job_2"), GameState.dive_found)


# Dives a site, night after night, until every one of job 2's records there is up (a few nights at most)
func dive_until_found(site: String, record_ids: Array) -> void:
	for night in 4:
		if record_ids.all(func(record_id): return record_id in records_found()):
			return
		dive_a_night(site)
	assert_array(records_found()).override_failure_message("%s never gave up %s" % [site, record_ids]).contains(record_ids)


func answer_the_call(director: RelayDirector) -> Dictionary:
	var call := director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)
	if call.is_empty():
		return call
	var runner := RelayRunner.new(call)
	runner.run_to_end_without_replies()
	for event in runner.action_events:
		if event.get("action", "") == "open_job":
			GameState.offer_job(event.job)
	GameState.mark_relay_played(call.id)
	return call


func solve() -> void:
	var board := JobBook.board(GameState.jobs, "job_2")
	for blank_index in ANSWERS.size():
		board.pick(blank_index, ANSWERS[blank_index], GameState.word_bank)
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	JobBook.keep_board(GameState.jobs, "job_2", board)


func test_job_2s_records_stay_off_the_floor_until_marta_offers_it() -> void:
	assert_array(pool_ids("arcade")).not_contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).not_contains(["job2_power_log"])
	GameState.offer_job("job_2")
	assert_array(pool_ids("arcade")).contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).contains(["job2_power_log"])


func test_marta_rings_with_job_2_on_the_call_after_her_hello() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	tell_job_1()
	assert_str(answer_the_call(director).id).is_equal("marta_hello")
	assert_str(JobBook.state(GameState.jobs, "job_2")).is_equal(JobBook.NOT_OFFERED)
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()  # "i'll ring when there is": not today
	GameState.day += 1
	var call := answer_the_call(director)
	assert_str(call.id).is_equal("marta_job_2")
	assert_str(JobBook.state(GameState.jobs, "job_2")).is_equal(JobBook.OPEN)
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()


func test_job_2_plays_from_the_arcade_and_the_drain_to_sefa() -> void:
	tell_job_1()
	GameState.offer_job("job_2")
	dive_until_found("arcade", ["job2_score_log", "job2_prize_ledger"])
	dive_until_found("drain", ["job2_power_log"])
	for word in ANSWERS:
		assert_bool(WordBank.has_word(GameState.word_bank, word)).override_failure_message(word).is_true()
	assert_str(Story.passerby("regular")[0].text).not_contains("framed")
	solve()
	var credits_before := GameState.credits
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, "job_2").effects)
	assert_int(GameState.credits - credits_before).is_equal(150)
	assert_str(JobBook.state(GameState.jobs, "job_2")).is_equal(JobBook.TOLD)
	assert_str(Story.passerby("regular")[0].text).contains("framed")


func test_the_finale_waits_for_job_2_to_be_told() -> void:
	tell_job_1()
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_7"])
	JobBook.close_job(GameState.jobs, "job_2")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_7"])


func test_once_job_2_is_told_its_leftover_records_leave_the_floor() -> void:
	# It can be solved without the score log (KESTREL is on the ledger too); an unfound leftover mustn't hog the pity rule
	GameState.offer_job("job_2")
	JobBook.close_job(GameState.jobs, "job_2")
	assert_array(pool_ids("arcade")).not_contains(["job2_score_log", "job2_prize_ledger"])
	assert_array(pool_ids("drain")).not_contains(["job2_power_log"])
