extends GdUnitTestSuite
# The terminal's BOARD app, played headless: up and down move between the blanks and CHECK, left and right (or
# act) change a blank's word through what the bank holds of its kind, and act on CHECK checks the whole board.
# Every change is kept in the job book, so the board is as you left it next time.

var bank: Array
var progress: Dictionary


func before_test() -> void:
	bank = [
		{"word": "MEI", "kind": "name", "source": "job1_sluice_roster"},
		{"word": "MIRA", "kind": "name", "source": "job1_ticket"},
		{"word": "YUKI", "kind": "name", "source": "job1_ticket"},
		{"word": "FLOODGATE OPS", "kind": "place", "source": "job1_filter_log"},
		{"word": "HELD", "kind": "status", "source": "job1_filter_log"},
		{"word": "CANCELLED", "kind": "status", "source": "job1_depot_log"},
	]
	progress = {}
	JobBook.open_job(progress, "job_1")


func open_app() -> BoardApp:
	return BoardApp.new(progress, bank)


func test_with_no_job_in_the_book_there_is_nothing_to_solve() -> void:
	var app := BoardApp.new({}, bank)
	assert_int(app.screen).is_equal(BoardApp.Screen.NO_JOB)
	app.move(1)
	app.press_act()
	assert_int(app.screen).is_equal(BoardApp.Screen.NO_JOB)


func test_it_opens_on_the_first_blank_of_the_open_job() -> void:
	var app := open_app()
	assert_int(app.screen).is_equal(BoardApp.Screen.BOARD)
	assert_str(app.job.title).is_equal("The unaddressed letter")
	assert_int(app.row).is_equal(0)


func test_up_and_down_move_through_the_blanks_to_check_and_stop_at_the_ends() -> void:
	var app := open_app()
	app.move(-1)
	assert_int(app.row).is_equal(0)
	for step in 10:
		app.move(1)
	assert_int(app.row).is_equal(app.check_row())
	assert_bool(app.on_check()).is_true()


func test_sideways_cycles_a_blank_through_its_kind_and_back_to_empty() -> void:
	var app := open_app()
	app.change_word(1)
	assert_str(app.board.picked_word(0)).is_equal("MEI")
	app.change_word(1)
	app.change_word(1)
	assert_str(app.board.picked_word(0)).is_equal("YUKI")
	app.change_word(1)
	assert_str(app.board.picked_word(0)).is_equal(DeduceBoard.NO_WORD)
	app.change_word(-1)
	assert_str(app.board.picked_word(0)).is_equal("YUKI")


func test_act_on_a_blank_changes_its_word_forwards() -> void:
	var app := open_app()
	app.press_act()
	assert_str(app.board.picked_word(0)).is_equal("MEI")


func test_a_blank_whose_kind_isnt_banked_yet_stays_empty() -> void:
	var app := BoardApp.new(progress, [{"word": "MIRA", "kind": "name", "source": "job1_ticket"}])
	app.move(3)  # The HELD blank: no status words yet
	app.change_word(1)
	assert_str(app.board.picked_word(3)).is_equal(DeduceBoard.NO_WORD)
	assert_str(app.feedback).is_equal(BoardApp.NO_WORDS_YET)


func test_checking_a_board_with_an_empty_blank_says_so() -> void:
	var app := open_app()
	app.move(app.check_row())
	app.press_act()
	assert_str(app.feedback).is_equal(DeduceBoard.INCOMPLETE)


func test_checking_a_wrong_board_says_one_is_wrong_and_keeps_the_answers() -> void:
	var app := open_app()
	fill(app, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])
	app.move(app.check_row())
	app.press_act()
	assert_str(app.feedback).is_equal(DeduceBoard.ONE_IS_WRONG)
	assert_str(app.board.picked_word(0)).is_equal("MEI")
	assert_str(JobBook.state(progress, "job_1")).is_equal(JobBook.OPEN)


func test_a_change_after_a_check_clears_what_the_check_said() -> void:
	var app := open_app()
	app.move(app.check_row())
	app.press_act()
	app.move(-app.check_row())
	app.change_word(1)
	assert_str(app.feedback).is_equal("")


func test_solving_the_board_tells_the_job_book_and_locks_the_board() -> void:
	var app := open_app()
	var solved_jobs := []
	app.solved.connect(func(job_id: String) -> void: solved_jobs.append(job_id))
	fill(app, ["MIRA", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])
	app.move(app.check_row())
	app.press_act()
	assert_str(app.feedback).is_equal(DeduceBoard.SOLVED)
	assert_array(solved_jobs).is_equal(["job_1"])
	assert_str(JobBook.state(progress, "job_1")).is_equal(JobBook.SOLVED)
	app.move(-app.check_row())
	app.change_word(1)
	assert_str(app.board.picked_word(0)).is_equal("MIRA")


func test_every_change_is_kept_so_the_board_reopens_as_it_was_left() -> void:
	var app := open_app()
	var times_kept := [0]
	app.kept.connect(func() -> void: times_kept[0] += 1)
	app.change_word(1)
	assert_int(times_kept[0]).is_equal(1)
	var reopened := open_app()
	assert_str(reopened.board.picked_word(0)).is_equal("MEI")


func test_each_line_reads_with_its_answers_in_place() -> void:
	var app := open_app()
	app.change_word(1)
	assert_array(app.line_parts(0)).is_equal([
		{"text": "The letter was from ", "blank": -1},
		{"text": "MEI", "blank": 0},
		{"text": ", who worked at ", "blank": -1},
		{"text": BoardApp.EMPTY_BLANK, "blank": 1},
		{"text": ".", "blank": -1},
	])


func test_up_from_the_first_blank_reaches_the_other_open_jobs() -> void:
	JobBook.open_job(progress, "job_3")
	JobBook.open_job(progress, "job_4")
	JobBook.close_job(progress, "job_1")
	var app := open_app()
	assert_array(app.open_jobs()).is_equal(["job_3", "job_4"])
	assert_str(app.job_id).is_equal("job_3")
	assert_int(app.row).is_equal(0)
	app.move(-1)
	assert_bool(app.on_job()).is_true()
	app.change_word(1)
	assert_str(app.job_id).is_equal("job_4")
	assert_str(app.job.id).is_equal("job_4")
	assert_bool(app.on_job()).is_true()
	app.change_word(1)
	assert_str(app.job_id).is_equal("job_3")


func test_act_on_the_job_steps_to_the_next() -> void:
	JobBook.open_job(progress, "job_3")
	var app := open_app()
	app.move(-1)
	app.press_act()
	assert_str(app.job_id).is_equal("job_3")


func test_each_job_keeps_its_own_answers_while_you_step_between_them() -> void:
	JobBook.open_job(progress, "job_3")
	var app := open_app()
	app.change_word(1)
	app.move(-1)
	app.change_word(1)
	app.change_word(1)
	assert_str(app.job_id).is_equal("job_1")
	assert_str(app.board.picked_word(0)).is_equal("MEI")


func test_one_open_job_has_nothing_to_step_to() -> void:
	var app := open_app()
	app.move(-1)
	assert_bool(app.on_job()).is_false()


# Puts each word in its blank in order, the way a player would: moving down and cycling sideways
func fill(app: BoardApp, words: Array) -> void:
	for blank_index in words.size():
		while app.row < blank_index:
			app.move(1)
		while app.board.picked_word(blank_index) != words[blank_index]:
			app.change_word(1)
