extends GameSuite
# Job 1, the unaddressed letter, played headless from the first haul to Yuki reading the letter, along each path
# its spec gives: the clean two nights, the wrong site on night two, and a messy haul that sends you back. Hauls are
# forced to an outcome; everything else is the game's own rules and data.

const ANSWERS := ["MIRA", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"]
const BOARD_ANSWERS := {"MIRA": true, "FLOODGATE OPS": true, "YUKI": true, "HELD": true, "CANCELLED": true}

var nights := 0


func before_test() -> void:
	super.before_test()
	nights = 0
	seed(5)


# One night moored at a site, each haul forced to the outcome given (clean when the list runs out)
func dive_a_night(site: String, outcomes: Array = []) -> Array[Dictionary]:
	nights += 1
	GameState.start_night(site)
	var landings: Array[Dictionary] = []
	var haul_index := 0
	while not GameState.night_dive.is_over():
		GameState.night_dive.begin_haul()
		GameState.night_dive.haul.outcome = outcomes[haul_index] if haul_index < outcomes.size() else HaulSim.CLEAN
		GameState.night_dive.haul.phase = HaulSim.DONE
		var landing := GameState.night_dive.finish_haul()
		GameState.record_landing(landing)
		landings.append(landing)
		haul_index += 1
	GameState.night_site = ""
	GameState.night_dive = null
	return landings


func said(beat: StoryBeat) -> String:
	return " / ".join(beat.lines.map(func(line: Dictionary) -> String: return line.text))


func banked(word: String) -> bool:
	return WordBank.has_word(GameState.word_bank, word)


func every_answer_banked() -> bool:
	return ANSWERS.all(banked)


# Fills the board through the BOARD app as a player would, checks it, then tells the job and visits Yuki
func solve_tell_and_visit_yuki() -> void:
	var app := BoardApp.new(GameState.jobs, GameState.word_bank)
	assert_int(app.screen).is_equal(BoardApp.Screen.BOARD)
	for blank_index in ANSWERS.size():
		while app.row < blank_index:
			app.move(1)
		var tries := 0
		while app.board.picked_word(blank_index) != ANSWERS[blank_index] and tries < 20:
			app.change_word(1)
			tries += 1
	app.move(app.check_row())
	app.press_act()
	assert_str(app.feedback).is_equal(DeduceBoard.SOLVED)
	assert_str(JobBook.job_to_tell(GameState.jobs)).is_equal("job_1")
	var credits_before := GameState.credits
	var telling := JobBook.telling(GameState.jobs, "job_1")
	GameState.apply_story_effects(telling.effects)
	assert_int(GameState.credits - credits_before).is_equal(int(JobBook.load_job("job_1").pay))
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.TOLD)
	var yuki := Story.yuki_visit()
	assert_str(yuki.lines[-1].text).contains("Leave me the letter")
	GameState.apply_story_effects(yuki.effects)
	assert_bool(GameState.flag(Story.YUKI_READ_THE_LETTER)).is_true()
	assert_str(said(Story.hex_visit())).contains("Twelve hundred and four")


func test_the_first_haul_of_the_game_is_the_letter_and_it_opens_the_job() -> void:
	GameState.start_night("drain")
	GameState.night_dive.begin_haul()
	assert_str(GameState.night_dive.record_coming_up().id).is_equal("job1_letter")
	GameState.night_dive.haul.outcome = HaulSim.MESSY
	GameState.night_dive.haul.phase = HaulSim.DONE
	var landing := GameState.night_dive.finish_haul()
	GameState.record_landing(landing)
	assert_array(landing.redacted).is_empty()
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.OPEN)
	for word: String in ["SLUICE", "PIER 4", "TRAM", "HALCYON", "KOI"]:
		assert_bool(banked(word)).override_failure_message(word).is_true()


func test_the_first_night_opens_the_job_at_every_site() -> void:
	for site: String in FishDb.SPOTS:
		GameState.reset()
		var landings := dive_a_night(site)
		assert_str(landings[0].record_id).override_failure_message(site).is_equal("job1_letter")
		assert_str(JobBook.state(GameState.jobs, "job_1")).override_failure_message(site).is_equal(JobBook.OPEN)


func test_the_letter_comes_up_once_wherever_it_was_found() -> void:
	dive_a_night("canal")
	for site: String in ["canal", "drain", "market"]:
		for landing in dive_a_night(site):
			assert_str(landing.record_id).override_failure_message(site).is_not_equal("job1_letter")


func test_a_snapped_letter_waits_at_the_next_site() -> void:
	dive_a_night("arcade", [HaulSim.SNAP, HaulSim.SNAP, HaulSim.SNAP])
	assert_str(dive_a_night("canal")[0].record_id).is_equal("job1_letter")


func test_a_save_that_told_the_job_without_the_letter_never_sees_it() -> void:
	JobBook.close_job(GameState.jobs, "job_1")
	assert_str(dive_a_night("canal")[0].record_id).is_not_equal("job1_letter")


func test_a_first_night_at_the_canal_still_leads_to_yuki() -> void:
	dive_a_night("canal")
	dive_a_night("drain")
	dive_a_night("market")
	assert_bool(every_answer_banked()).is_true()
	solve_tell_and_visit_yuki()


func test_the_clean_path_takes_two_nights() -> void:
	var night_1 := dive_a_night("drain")
	assert_str(night_1[0].record_id).is_equal("job1_letter")
	assert_str(night_1[1].record_id).is_equal("job1_filter_log")
	assert_bool(banked("HELD") and banked("FLOODGATE OPS")).is_true()
	assert_bool(every_answer_banked()).is_false()
	dive_a_night("market")
	assert_bool(every_answer_banked()).is_true()
	assert_int(nights).is_equal(2)
	solve_tell_and_visit_yuki()


func test_the_wrong_site_on_night_two_takes_three_nights() -> void:
	dive_a_night("drain")
	var pier := dive_a_night("estuary")
	assert_bool(pier.any(func(landing: Dictionary) -> bool: return landing.record_id == "job1_harbour_log")).is_true()
	assert_bool(banked("BELL")).is_true()
	assert_bool(every_answer_banked()).is_false()
	dive_a_night("market")
	assert_bool(every_answer_banked()).is_true()
	assert_int(nights).is_equal(3)
	solve_tell_and_visit_yuki()


func test_a_messy_haul_on_an_answer_sends_you_back_for_a_third_night() -> void:
	# The pity rule brings a messy record straight back up while the night lasts; snapping that second go leaves
	# its words redacted until another night
	var night_1 := dive_a_night("drain", [HaulSim.CLEAN, HaulSim.MESSY, HaulSim.SNAP])
	var messy: Dictionary = night_1[1]
	assert_str(messy.record_id).is_equal("job1_filter_log")
	assert_str(night_1[2].record_id).is_equal("job1_filter_log")
	var answer_redacted: bool = messy.redacted.any(func(word: String) -> bool: return BOARD_ANSWERS.has(word))
	assert_bool(answer_redacted).override_failure_message("seed 5 should redact an answer; pick another seed").is_true()
	for word: String in messy.redacted:
		assert_bool(banked(word)).override_failure_message(word).is_false()
	dive_a_night("market")
	assert_bool(every_answer_banked()).is_false()
	dive_a_night("drain")
	assert_bool(every_answer_banked()).is_true()
	assert_int(nights).is_equal(3)
	solve_tell_and_visit_yuki()


func test_yuki_is_curt_until_the_job_is_told() -> void:
	var previous_visit := Story.yuki_visit()
	assert_str(previous_visit.lines[0].text).contains("If you're selling something")
	assert_array(previous_visit.effects).is_empty()


func test_after_the_letter_yuki_has_a_new_line_and_hex_has_said_his_piece_once() -> void:
	GameState.jobs = {"job_1": {"state": JobBook.TOLD, "picks": []}}
	GameState.set_flag("job_1_told")
	GameState.apply_story_effects(Story.yuki_visit().effects)
	GameState.apply_story_effects(Story.hex_visit().effects)
	assert_str(Story.yuki_visit().lines[0].text).contains("up the hill")
	assert_str(said(Story.hex_visit())).not_contains("Twelve hundred and four")
