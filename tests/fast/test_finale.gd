extends GameSuite
# The finale is reached through jobs, not lucky casts. TIDEWARDEN's six logs are job records: logs 0412-0414 are
# job 7 (Hex offers it once the earlier jobs are told; Rui is the client), logs 0502-1204 are job 8 (the seawall
# rings over the relay after the ending). A job that waits to be offered keeps its records off the canal floor.

const JOB_7_ANSWERS := ["AXIOM", "MEI", "REFUSES", "BELL", "TIDEWARDEN"]
const JOB_8_ANSWERS := ["SIGNS", "OUTER GATE", "DECOMMISSION", "OPERATOR"]

func before_test() -> void:
	super.before_test()
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)
	seed(11)

# Jobs 1-6 told, as the finale needs
func tell_the_earlier_jobs() -> void:
	for job_id: String in ["job_1", "job_2", "job_3", "job_4", "job_5", "job_6"]:
		JobBook.close_job(GameState.jobs, job_id)
		GameState.flags[job_id + "_told"] = true

func effects_of_kind(beat: StoryBeat, kind: String) -> Array:
	return beat.effects.filter(func(effect: Dictionary) -> bool: return effect.effect == kind)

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

func solve(job_id: String, answers: Array) -> void:
	var board := JobBook.board(GameState.jobs, job_id)
	var bank_words: Array = GameState.word_bank
	for blank_index in answers.size():
		assert_bool(board.pick(blank_index, answers[blank_index], bank_words)).override_failure_message(answers[blank_index]).is_true()
	assert_str(board.check()).override_failure_message("%s's board didn't solve" % job_id).is_equal(DeduceBoard.SOLVED)
	JobBook.keep_board(GameState.jobs, job_id, board)

func tell(job_id: String) -> void:
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal(job_id)
	GameState.apply_story_effects(JobBook.telling(GameState.jobs, job_id).effects)

# --- offering ---

func test_job_7_waits_for_the_earlier_jobs_to_be_told() -> void:
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).is_empty()
	tell_the_earlier_jobs()
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains_exactly(["job_7"])
	JobBook.open_job(GameState.jobs, "job_7")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).is_empty()

func test_job_8_waits_for_the_ending() -> void:
	tell_the_earlier_jobs()
	JobBook.close_job(GameState.jobs, "job_7")
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).not_contains(["job_8"])
	GameState.flags["ending_seen"] = true
	assert_array(JobBook.ready_to_offer(GameState.jobs, GameState.flags)).contains(["job_8"])

func test_a_job_waiting_to_be_offered_keeps_its_records_off_the_canal_floor() -> void:
	assert_array(pool_ids("canal")).not_contains(["job7_log_0412"])
	assert_array(pool_ids("drain")).contains(["job1_letter"])  # Job 1 opens by its own first record
	JobBook.open_job(GameState.jobs, "job_7")
	assert_array(pool_ids("canal")).contains(["job7_log_0412"])

func test_a_night_dive_only_hauls_records_in_play() -> void:
	GameState.start_night("canal")
	var ids: Array = GameState.night_dive.pool.map(func(record: Dictionary) -> String: return record.id)
	assert_array(ids).not_contains(["job7_log_0412"])

func test_hex_offers_job_7_once_the_earlier_jobs_are_told() -> void:
	GameState.talked_to["hex"] = true
	GameState.flags[Story.HEX_ON_THE_LETTER] = true
	assert_array(effects_of_kind(Story.hex_visit(), StoryEffect.OPEN_JOB)).is_empty()
	tell_the_earlier_jobs()
	var offer := Story.hex_visit()
	assert_array(effects_of_kind(offer, StoryEffect.OPEN_JOB)).is_equal([StoryEffect.open_job("job_7")])
	assert_str(offer.lines[-1].text).contains("Auntie's wife ran the sluices")
	GameState.apply_story_effects(offer.effects)
	assert_str(JobBook.state(GameState.jobs, "job_7")).is_equal(JobBook.OPEN)
	assert_array(effects_of_kind(Story.hex_visit(), StoryEffect.OPEN_JOB)).is_empty()

func test_hex_finishes_with_the_letter_before_he_offers_the_finale() -> void:
	GameState.talked_to["hex"] = true
	tell_the_earlier_jobs()
	GameState.flags[Story.YUKI_READ_THE_LETTER] = true
	assert_array(effects_of_kind(Story.hex_visit(), StoryEffect.OPEN_JOB)).is_empty()

func test_the_seawall_rings_after_the_ending_and_offers_job_8() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	GameState.relay_played.append_array(["marta_hello", "marta_job_2", "marta_job_3", "marta_job_4", "marta_job_5", "marta_job_6"])
	GameState.upgrades["antenna"] = 1  # The seawall is far off: its call needs an antenna (K3)
	tell_the_earlier_jobs()
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	GameState.flags["ending_seen"] = true
	var incoming_call := director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)
	assert_str(incoming_call.get("contact", "")).is_equal("tidewarden")
	var runner := RelayRunner.new(incoming_call)
	runner.run_to_end_without_replies()
	assert_array(runner.action_events.map(func(event: Dictionary) -> String: return event.get("job", ""))).contains_exactly(["job_8"])

# --- the finale, played ---

func test_job_7_plays_from_the_offer_to_the_koi() -> void:
	tell_the_earlier_jobs()
	GameState.talked_to["hex"] = true
	GameState.flags[Story.HEX_ON_THE_LETTER] = true
	GameState.apply_story_effects(Story.hex_visit().effects)
	for site: String in ["canal", "drain", "floodgate"]:
		dive_a_night(site)
	for word: String in JOB_7_ANSWERS:
		assert_bool(WordBank.has_word(GameState.word_bank, word)).override_failure_message(word).is_true()
	solve("job_7", JOB_7_ANSWERS)
	GameState.talked_to["rui"] = true
	assert_bool(Story.rui_greeting().is_empty()).is_true()  # Not until it's told
	tell("job_7")
	assert_bool(GameState.flag("job_7_told")).is_true()
	var rui := Story.rui_greeting()
	assert_str(rui.lines[1].text).contains("Mei rang the bell")
	GameState.apply_story_effects(rui.effects)
	assert_bool(GameState.flag("koi_released")).is_true()

func test_job_8_makes_you_the_operator() -> void:
	tell_the_earlier_jobs()
	JobBook.close_job(GameState.jobs, "job_7")
	GameState.flags["ending_seen"] = true
	assert_bool(GameState.offer_job("job_8")).is_true()
	for site: String in ["arcade", "floodgate", "estuary"]:
		dive_a_night(site)
	solve("job_8", JOB_8_ANSWERS)
	tell("job_8")
	assert_bool(GameState.flag("operator")).is_true()

# --- the shards are gone from the water ---

func test_no_fish_is_a_data_shard_any_more() -> void:
	for fish: Dictionary in FishDb.all():
		assert_str(fish.get("kind", "fish")).override_failure_message(fish.id).is_not_equal("data")
