extends GameSuite
# The four passersby on the quays are dock regulars now, each with a name, a job of their own to come (Phase 8)
# and lines that move with the story: their own job told, the finale opened and told, the koi, the ending.

const REGULARS := ["courier", "watcher", "bo", "regular"]

func said(id: String) -> String:
	return " / ".join(Story.passerby(id).map(func(line: Dictionary) -> String: return line.text))

func speakers(id: String) -> Array:
	return Story.passerby(id).map(func(line: Dictionary) -> String: return line.who)

func tell(job_id: String) -> void:
	JobBook.close_job(GameState.jobs, job_id)

func test_the_regulars_have_names() -> void:
	assert_dict(Story.PASSERBY_NAMES).contains_key_value("courier", "Pell")
	assert_dict(Story.PASSERBY_NAMES).contains_key_value("watcher", "Ines")
	assert_dict(Story.PASSERBY_NAMES).contains_key_value("bo", "Old Bo")
	assert_dict(Story.PASSERBY_NAMES).contains_key_value("regular", "Sefa")

func test_every_regular_has_a_word_at_every_point_in_the_story() -> void:
	var stages := [
		func() -> void: pass,
		func() -> void: GameState.set_flag("job_1_told"),
		func() -> void: JobBook.open_job(GameState.jobs, "job_7"),
		func() -> void: GameState.set_flag(Story.JOB_7_TOLD),
		func() -> void: GameState.set_flag("koi_released"),
		func() -> void: GameState.set_flag("ending_seen"),
	]
	for stage: Callable in stages:
		stage.call()
		for id: String in REGULARS:
			assert_array(Story.passerby(id)).override_failure_message(id).is_not_empty()
			for who: String in speakers(id):
				assert_str(who).is_equal(Story.PASSERBY_NAMES[id])

func test_each_regular_changes_once_their_own_job_is_told() -> void:
	for id: String in REGULARS:
		var previous_line := said(id)
		tell(Story.REGULAR_JOBS[id])
		assert_str(said(id)).override_failure_message(id).is_not_equal(previous_line)

func test_each_regular_has_something_to_say_about_the_finale() -> void:
	for id: String in REGULARS:
		var previous_line := said(id)
		GameState.set_flag(Story.JOB_7_TOLD)
		assert_str(said(id)).override_failure_message(id).is_not_equal(previous_line)
		GameState.flags.erase(Story.JOB_7_TOLD)

func test_yuki_goes_up_the_hill_after_the_finale() -> void:
	GameState.set_flag("job_1_told")
	GameState.set_flag(Story.YUKI_READ_THE_LETTER)
	assert_str(Story.yuki_visit().lines[0].text).contains("keep meaning to")
	GameState.set_flag(Story.JOB_7_TOLD)
	assert_str(Story.yuki_visit().lines[0].text).contains("up the hill")
	assert_str(Story.yuki_visit().lines[0].text).not_contains("keep meaning to")

func test_news_of_the_finale_outranks_their_own_old_news() -> void:
	for id: String in REGULARS:
		tell(Story.REGULAR_JOBS[id])
	var own_news := said("watcher")
	JobBook.open_job(GameState.jobs, "job_7")
	assert_str(said("watcher")).is_not_equal(own_news)

func test_the_koi_are_news_on_the_quays_until_the_ending() -> void:
	GameState.set_flag(Story.JOB_7_TOLD)
	var finale_news := said("regular")
	GameState.set_flag("koi_released")
	var koi_news := said("regular")
	assert_str(koi_news).is_not_equal(finale_news)
	assert_str(koi_news).contains("canal")
