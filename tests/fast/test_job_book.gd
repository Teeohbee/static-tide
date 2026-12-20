extends GdUnitTestSuite
# The job book: jobs are data in data/jobs/, and the player's progress on each (offered, its board's answers,
# solved) is a plain Dictionary that GameState saves. Then data checks over every job file: its board loads, its
# records are in the dive sites, every answer can be landed from the job's own records, and every word on its
# board can be landed somewhere.

const SITES_PATH := "res://data/dive_sites.json"

var bank := [
	{"word": "MIRA", "kind": "name"}, {"word": "MEI", "kind": "name"}, {"word": "YUKI", "kind": "name"},
	{"word": "FLOODGATE OPS", "kind": "place"}, {"word": "HELD", "kind": "status"},
	{"word": "CANCELLED", "kind": "status"},
]


func test_a_job_not_yet_offered_has_no_state() -> void:
	assert_str(JobBook.state({}, "job_1")).is_equal(JobBook.NOT_OFFERED)


func test_opening_a_job_puts_it_in_the_book_once() -> void:
	var progress := {}
	JobBook.open_job(progress, "job_1")
	assert_str(JobBook.state(progress, "job_1")).is_equal(JobBook.OPEN)
	progress.job_1.picks = ["MEI"]
	JobBook.open_job(progress, "job_1")
	assert_str(progress.job_1.picks[0]).is_equal("MEI")


func test_a_new_jobs_board_has_every_blank_empty() -> void:
	var progress := {}
	JobBook.open_job(progress, "job_1")
	var board := JobBook.board(progress, "job_1")
	assert_int(board.blank_count()).is_equal(5)
	for blank_index in board.blank_count():
		assert_str(board.picked_word(blank_index)).is_equal(DeduceBoard.NO_WORD)


func test_a_boards_answers_are_kept_between_nights() -> void:
	var progress := {}
	JobBook.open_job(progress, "job_1")
	var board := JobBook.board(progress, "job_1")
	board.pick(0, "MEI", bank)
	board.pick(3, "HELD", bank)
	JobBook.keep_board(progress, "job_1", board)
	var saved_and_loaded: Dictionary = JSON.parse_string(JSON.stringify(progress))
	var board_tomorrow := JobBook.board(saved_and_loaded, "job_1")
	assert_str(board_tomorrow.picked_word(0)).is_equal("MEI")
	assert_str(board_tomorrow.picked_word(3)).is_equal("HELD")
	assert_str(board_tomorrow.picked_word(1)).is_equal(DeduceBoard.NO_WORD)
	assert_str(JobBook.state(saved_and_loaded, "job_1")).is_equal(JobBook.OPEN)


func test_a_solved_board_marks_the_job_solved_and_stays_locked() -> void:
	var progress := {}
	JobBook.open_job(progress, "job_1")
	var board := JobBook.board(progress, "job_1")
	for pick: Array in [[0, "MIRA"], [1, "FLOODGATE OPS"], [2, "YUKI"], [3, "HELD"], [4, "CANCELLED"]]:
		board.pick(pick[0], pick[1], bank)
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	JobBook.keep_board(progress, "job_1", board)
	assert_str(JobBook.state(progress, "job_1")).is_equal(JobBook.SOLVED)
	var board_again := JobBook.board(progress, "job_1")
	assert_bool(board_again.solved).is_true()
	assert_bool(board_again.pick(0, "MEI", bank)).is_false()


func test_saved_answers_that_dont_fit_the_board_are_dropped() -> void:
	var progress := {"job_1": {"state": JobBook.OPEN, "picks": ["MIRA"]}}
	var board := JobBook.board(progress, "job_1")
	assert_str(board.picked_word(0)).is_equal("MIRA")
	assert_str(board.picked_word(4)).is_equal(DeduceBoard.NO_WORD)


func test_a_jobs_records_are_ticked_off_as_they_land() -> void:
	var job := JobBook.load_job("job_1")
	var found := {"drain": {"job1_letter": [], "job1_filter_log": ["PASSED"], "drain_crew_chat": []}}
	assert_array(JobBook.records_found(job, found)).contains_exactly(["job1_letter", "job1_filter_log"])


func test_an_unknown_job_loads_as_nothing() -> void:
	assert_dict(JobBook.load_job("no_such_job")).is_empty()
	assert_object(JobBook.board({}, "no_such_job")).is_null()


# Data checks over every job file

func site_records() -> Dictionary:  # record id -> {record, site}
	var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITES_PATH))
	var records := {}
	for site_id: String in sites:
		if site_id.begins_with("_"):
			continue
		for record: Dictionary in sites[site_id]:
			records[record.id] = {"record": record, "site": site_id}
	return records


func board_words(board_data: Dictionary) -> Array:
	var words := []
	for line: Dictionary in board_data.lines:
		for blank: Dictionary in line.blanks:
			words.append(blank.answer)
			words.append_array(blank.decoys)
	return words


func test_there_is_at_least_one_job() -> void:
	assert_array(JobBook.job_ids()).contains(["job_1"])


func test_every_job_names_its_client_and_its_board_loads() -> void:
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		assert_str(job.get("id", "")).override_failure_message("%s's id" % job_id).is_equal(job_id)
		assert_str(job.get("client", "")).override_failure_message("%s has no client" % job_id).is_not_empty()
		assert_str(job.get("title", "")).override_failure_message("%s has no title" % job_id).is_not_empty()
		assert_object(DeduceBoard.load_board(job.board)).override_failure_message("%s's board" % job_id).is_not_null()


func test_every_jobs_records_are_job_records_in_the_dive_sites_across_two_sites_or_more() -> void:
	var records := site_records()
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		var sites_used := {}
		for record_id: String in job.records:
			assert_bool(records.has(record_id)).override_failure_message(
				"%s's record %s isn't in any dive site" % [job_id, record_id]).is_true()
			if not records.has(record_id):
				continue
			assert_str(records[record_id].record.kind).is_equal("job")
			sites_used[records[record_id].site] = true
		assert_int(sites_used.size()).override_failure_message(
			"%s's records are all at one site; a job needs two at least" % job_id).is_greater_equal(2)


func test_every_answer_can_be_landed_from_the_jobs_own_records() -> void:
	var records := site_records()
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		var own_words := []
		for record_id: String in job.records:
			own_words.append_array(records.get(record_id, {}).get("record", {}).get("words", []))
		var board_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(job.board))
		for line: Dictionary in board_data.lines:
			for blank: Dictionary in line.blanks:
				assert_bool(blank.answer in own_words).override_failure_message(
					"%s's answer %s isn't on any of its records" % [job_id, blank.answer]).is_true()


func test_every_word_on_a_board_can_be_landed_somewhere() -> void:
	var landable := {}
	for entry: Dictionary in site_records().values():
		for word: String in entry.record.words:
			landable[word] = true
	for job_id in JobBook.job_ids():
		var board_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JobBook.load_job(job_id).board))
		for word: String in board_words(board_data):
			assert_bool(landable.has(word)).override_failure_message(
				"%s's board word %s can't be landed at any site" % [job_id, word]).is_true()


func test_a_told_jobs_leftover_records_leave_the_floor() -> void:
	# A job can be told with a record still unfound; it mustn't take the pity haul from a job still open
	var progress := {}
	var drain_ids := func() -> Array:
		return JobBook.pool_in_play(DiveSession.site_pool("drain"), progress).map(func(record: Dictionary) -> String: return record.id)
	assert_array(drain_ids.call()).contains(["job1_letter", "job1_filter_log"])
	JobBook.close_job(progress, "job_1")
	assert_array(drain_ids.call()).not_contains(["job1_letter", "job1_filter_log"])
