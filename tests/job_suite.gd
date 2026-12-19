@abstract
class_name JobSuite
extends GameSuite
# Base for suites that play a job headless: dive sites with every haul forced clean, answer relay calls, fill a board
# and tell the job. Everything else is the game's own rules and data.


func before_test() -> void:
	super.before_test()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)


func pool_ids(site: String) -> Array:
	return JobBook.pool_in_play(DiveSession.site_pool(site), GameState.jobs).map(func(record: Dictionary) -> String: return record.id)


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


func records_found(job_id: String) -> Array[String]:
	return JobBook.records_found(JobBook.load_job(job_id), GameState.dive_found)


# Dives a site, night after night, until every one of these records is up (a few nights at most)
func dive_until_found(job_id: String, site: String, record_ids: Array) -> void:
	for night in 4:
		if record_ids.all(func(record_id: String) -> bool: return record_id in records_found(job_id)):
			return
		dive_a_night(site)
	assert_array(records_found(job_id)).override_failure_message("%s never gave up %s" % [site, record_ids]).contains(record_ids)


# Plays the call due on arriving at the hub to the end, opening any job it offers. {} if none was due.
func answer_the_call(director: RelayDirector) -> Dictionary:
	var incoming_call := director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)
	if incoming_call.is_empty():
		return incoming_call
	var runner := RelayRunner.new(incoming_call)
	runner.run_to_end_without_replies()
	for event in runner.action_events:
		if event.get("action", "") == RelayScripts.ACTION_OPEN_JOB:
			GameState.offer_job(event.job)
	GameState.mark_relay_played(incoming_call.id)
	return incoming_call


func solve(job_id: String, answers: Array) -> void:
	var board := JobBook.board(GameState.jobs, job_id)
	for blank_index in answers.size():
		assert_bool(board.pick(blank_index, answers[blank_index], GameState.word_bank)).override_failure_message(answers[blank_index]).is_true()
	assert_str(board.check()).override_failure_message("%s's board didn't solve" % job_id).is_equal(DeduceBoard.SOLVED)
	JobBook.keep_board(GameState.jobs, job_id, board)


# Tells a solved job; returns what it paid
func tell(job_id: String) -> int:
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal(job_id)
	var credits_before := GameState.credits
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, job_id).effects)
	assert_str(JobBook.state(GameState.jobs, job_id)).is_equal(JobBook.TOLD)
	return GameState.credits - credits_before


# Marks jobs told without playing them, with their telling flags, as later jobs need
func mark_told(job_ids: Array) -> void:
	for job_id: String in job_ids:
		JobBook.close_job(GameState.jobs, job_id)
		for flag_name: String in JobBook.load_job(job_id).get("telling_flags", []):
			GameState.flags[flag_name] = true


# Every job the finale (job 7) waits for told, except this one
func mark_the_finales_other_jobs_told(except_job_id: String) -> void:
	var waits_for: Array = JobBook.load_job("job_7").opens_after.jobs_told
	mark_told(waits_for.filter(func(job_id: String) -> bool: return job_id != except_job_id))
