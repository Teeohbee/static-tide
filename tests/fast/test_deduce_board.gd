extends GdUnitTestSuite
# Job 1's board, played every way it can be: each line's answer, each decoy, partial boards, batch checks, the
# "one of these is wrong" signal and changing answers between checks. The bank is passed in as plain entries,
# {"word": "MIRA", "kind": "name"}, until the WordBank (plan row X1) exists.

const JOB_1_PATH := "res://data/boards/job_1.json"

var board_data: Dictionary
# Every answer and decoy on job 1's board, tagged with the kind of blank it belongs to: the bank as it stands
# once both job 1 sites have been hauled, plus one word of a kind no blank asks for
var full_bank: Array = []


func before() -> void:
	board_data = JSON.parse_string(FileAccess.get_file_as_string(JOB_1_PATH))
	var words_seen: Dictionary = {}
	for line: Dictionary in board_data.lines:
		for blank: Dictionary in line.blanks:
			var words_for_blank: Array = [blank.answer]
			words_for_blank.append_array(blank.decoys)
			for word: String in words_for_blank:
				if not words_seen.has(word):
					words_seen[word] = true
					full_bank.append({"word": word, "kind": blank.kind})
	full_bank.append({"word": "KOI", "kind": "thing"})


func job_1_board() -> DeduceBoard:
	return DeduceBoard.new(board_data)


# The right answer for each blank, in board order
func job_1_answers() -> Array[String]:
	var answers: Array[String] = []
	for line: Dictionary in board_data.lines:
		for blank: Dictionary in line.blanks:
			answers.append(blank.answer)
	return answers


func job_1_decoys(blank_index: int) -> Array:
	var blank_number := 0
	for line: Dictionary in board_data.lines:
		for blank: Dictionary in line.blanks:
			if blank_number == blank_index:
				return blank.decoys
			blank_number += 1
	return []


func fill(board: DeduceBoard, words: Array[String]) -> void:
	for blank_index in words.size():
		assert_bool(board.pick(blank_index, words[blank_index], full_bank)).is_true()


# --- The data ---

func test_job_1_board_data_is_well_formed() -> void:
	assert_str(board_data.job).is_equal("job_1")
	assert_array(board_data.lines).is_not_empty()
	var kind_of_word: Dictionary = {}
	for line: Dictionary in board_data.lines:
		var text: String = line.text
		assert_array(line.blanks).is_not_empty()
		# Each blank fills one "___" in the sentence, left to right
		assert_int(text.count(DeduceBoard.BLANK_MARK)).is_equal(line.blanks.size())
		for blank: Dictionary in line.blanks:
			assert_array(DeduceBoard.KINDS).contains([blank.kind])
			var answer: String = blank.answer
			assert_str(answer).is_not_empty()
			assert_str(answer).is_equal(answer.to_upper())
			assert_array(blank.decoys).is_not_empty()
			assert_array(blank.decoys).not_contains([answer])
			var distinct_decoys: Dictionary = {}
			for decoy: String in blank.decoys:
				distinct_decoys[decoy] = true
			assert_int(distinct_decoys.size()).is_equal(blank.decoys.size())
			# A word has one kind wherever it turns up, so the bank can tag it once
			var words_for_blank: Array = [answer]
			words_for_blank.append_array(blank.decoys)
			for word: String in words_for_blank:
				if kind_of_word.has(word):
					assert_str(kind_of_word[word]).override_failure_message(word + " has two kinds").is_equal(blank.kind)
				kind_of_word[word] = blank.kind


func test_job_1_board_matches_the_spec() -> void:
	var board := job_1_board()
	assert_str(board.job).is_equal("job_1")
	assert_int(board.line_count()).is_equal(4)
	assert_int(board.blank_count()).is_equal(5)
	var kinds: Array[String] = []
	for blank_index in board.blank_count():
		kinds.append(board.blank_kind(blank_index))
	assert_array(kinds).is_equal(["name", "place", "name", "status", "status"])
	assert_array(board.blanks_in_line(0)).is_equal([0, 1])
	assert_array(board.blanks_in_line(1)).is_equal([2])
	assert_array(board.blanks_in_line(2)).is_equal([3])
	assert_array(board.blanks_in_line(3)).is_equal([4])
	assert_str(board.line_text(0)).is_equal("The letter was from ___, who worked at ___.")
	assert_array(job_1_answers()).is_equal(["MIRA", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])


func test_load_board_reads_job_1_from_its_file() -> void:
	var board := DeduceBoard.load_board(JOB_1_PATH)
	assert_int(board.blank_count()).is_equal(5)
	assert_str(board.line_text(3)).is_equal("The writer never reached the pier because the last tram was ___.")


# --- Choosing words from the bank ---

func test_each_blank_offers_the_bank_words_of_its_kind() -> void:
	var board := job_1_board()
	assert_array(board.choices_for_blank(0, full_bank)).contains_exactly_in_any_order(
		["MIRA", "MEI", "KENJI", "OSKAR", "YUKI"])
	assert_array(board.choices_for_blank(1, full_bank)).contains_exactly_in_any_order(
		["FLOODGATE OPS", "SALTLIGHT", "HALCYON", "PIER 4"])
	assert_array(board.choices_for_blank(2, full_bank)).contains_exactly_in_any_order(
		["MIRA", "MEI", "KENJI", "OSKAR", "YUKI"])
	# The two status lines share one pool, so the player has to read which record says what
	var status_words := ["HELD", "PASSED", "DELAYED", "CANCELLED", "REFUNDED"]
	assert_array(board.choices_for_blank(3, full_bank)).contains_exactly_in_any_order(status_words)
	assert_array(board.choices_for_blank(4, full_bank)).contains_exactly_in_any_order(status_words)


func test_every_answer_and_every_decoy_can_be_picked_for_its_blank() -> void:
	var answers := job_1_answers()
	for blank_index in answers.size():
		var words_for_blank: Array = [answers[blank_index]]
		words_for_blank.append_array(job_1_decoys(blank_index))
		for word: String in words_for_blank:
			var board := job_1_board()
			assert_bool(board.pick(blank_index, word, full_bank)).override_failure_message(word).is_true()
			assert_str(board.picked_word(blank_index)).is_equal(word)


func test_an_empty_bank_offers_nothing_and_takes_nothing() -> void:
	var board := job_1_board()
	for blank_index in board.blank_count():
		assert_array(board.choices_for_blank(blank_index, [])).is_empty()
		assert_bool(board.pick(blank_index, job_1_answers()[blank_index], [])).is_false()
		assert_str(board.picked_word(blank_index)).is_empty()


func test_a_word_not_in_the_bank_cannot_be_picked() -> void:
	var board := job_1_board()
	assert_bool(board.pick(0, "MARTA", full_bank)).is_false()
	assert_str(board.picked_word(0)).is_empty()


func test_a_word_of_another_kind_cannot_be_picked() -> void:
	var board := job_1_board()
	assert_bool(board.pick(0, "FLOODGATE OPS", full_bank)).is_false()  # A place in a name blank
	assert_bool(board.pick(3, "KOI", full_bank)).is_false()  # A thing in a status blank
	assert_bool(board.pick(1, "MIRA", full_bank)).is_false()
	for blank_index in board.blank_count():
		assert_str(board.picked_word(blank_index)).is_empty()


func test_after_night_one_only_the_drain_words_are_offered() -> void:
	# The Drain's records: the letter, the filter log and the sluice roster (the job 1 spec, night 1)
	var night_one_bank: Array = [
		{"word": "SLUICE", "kind": "thing"}, {"word": "PIER 4", "kind": "place"}, {"word": "TRAM", "kind": "thing"},
		{"word": "HALCYON", "kind": "place"}, {"word": "KOI", "kind": "thing"}, {"word": "HELD", "kind": "status"},
		{"word": "SALTLIGHT", "kind": "place"}, {"word": "FLOODGATE OPS", "kind": "place"},
		{"word": "PASSED", "kind": "status"}, {"word": "MEI", "kind": "name"}, {"word": "KENJI", "kind": "name"},
		{"word": "OSKAR", "kind": "name"},
	]
	var board := job_1_board()
	# MEI is the red herring for the writer: only decoys are on offer until the depot is hauled
	assert_array(board.choices_for_blank(0, night_one_bank)).contains_exactly_in_any_order(["MEI", "KENJI", "OSKAR"])
	assert_bool(board.pick(0, "MIRA", night_one_bank)).is_false()
	assert_bool(board.pick(1, "FLOODGATE OPS", night_one_bank)).is_true()
	assert_bool(board.pick(3, "HELD", night_one_bank)).is_true()
	assert_bool(board.pick(0, "MEI", night_one_bank)).is_true()
	assert_array(board.choices_for_blank(4, night_one_bank)).contains_exactly_in_any_order(["HELD", "PASSED"])
	assert_str(board.check()).is_equal(DeduceBoard.INCOMPLETE)


func test_the_same_word_can_sit_in_two_blanks() -> void:
	var board := job_1_board()
	assert_bool(board.pick(3, "HELD", full_bank)).is_true()
	assert_bool(board.pick(4, "HELD", full_bank)).is_true()
	assert_str(board.picked_word(3)).is_equal("HELD")
	assert_str(board.picked_word(4)).is_equal("HELD")


func test_a_blank_out_of_range_is_refused() -> void:
	var board := job_1_board()
	assert_bool(board.pick(-1, "MIRA", full_bank)).is_false()
	assert_bool(board.pick(5, "MIRA", full_bank)).is_false()
	assert_array(board.choices_for_blank(5, full_bank)).is_empty()
	assert_str(board.picked_word(5)).is_empty()


# --- Checking as a batch ---

func test_an_empty_board_is_incomplete() -> void:
	var board := job_1_board()
	assert_bool(board.is_complete()).is_false()
	assert_str(board.check()).is_equal(DeduceBoard.INCOMPLETE)
	assert_bool(board.solved).is_false()


func test_a_partly_filled_board_is_incomplete_even_when_every_pick_is_right() -> void:
	var answers := job_1_answers()
	# Leave each blank empty in turn, with every other blank right
	for empty_blank in answers.size():
		var board := job_1_board()
		for blank_index in answers.size():
			if blank_index != empty_blank:
				board.pick(blank_index, answers[blank_index], full_bank)
		assert_bool(board.is_complete()).is_false()
		assert_str(board.check()).is_equal(DeduceBoard.INCOMPLETE)
		assert_bool(board.solved).is_false()


func test_every_right_answer_solves_the_board() -> void:
	var board := job_1_board()
	fill(board, job_1_answers())
	assert_bool(board.is_complete()).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	assert_bool(board.solved).is_true()


func test_any_single_decoy_says_one_of_these_is_wrong() -> void:
	var answers := job_1_answers()
	for wrong_blank in answers.size():
		for decoy: String in job_1_decoys(wrong_blank):
			var board := job_1_board()
			var words: Array[String] = answers.duplicate()
			words[wrong_blank] = decoy
			fill(board, words)
			assert_str(board.check()).override_failure_message(decoy).is_equal(DeduceBoard.ONE_IS_WRONG)
			assert_bool(board.solved).is_false()


func test_several_wrong_answers_give_the_same_signal_as_one() -> void:
	# The board never says how many are wrong, or which
	var board := job_1_board()
	fill(board, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "DELAYED"])
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	var all_wrong := job_1_board()
	fill(all_wrong, ["MEI", "SALTLIGHT", "MIRA", "PASSED", "DELAYED"])
	assert_str(all_wrong.check()).is_equal(DeduceBoard.ONE_IS_WRONG)


func test_the_answers_swapped_between_matching_blanks_are_wrong() -> void:
	var names_swapped := job_1_board()
	fill(names_swapped, ["YUKI", "FLOODGATE OPS", "MIRA", "HELD", "CANCELLED"])
	assert_str(names_swapped.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	var statuses_swapped := job_1_board()
	fill(statuses_swapped, ["MIRA", "FLOODGATE OPS", "YUKI", "CANCELLED", "HELD"])
	assert_str(statuses_swapped.check()).is_equal(DeduceBoard.ONE_IS_WRONG)


func test_only_one_way_to_fill_the_board_solves_it() -> void:
	# Every combination the full bank allows: 5 names x 4 places x 5 names x 5 statuses x 5 statuses
	var choices: Array = []
	var probe := job_1_board()
	for blank_index in probe.blank_count():
		choices.append(probe.choices_for_blank(blank_index, full_bank))
	var combinations_tried := 0
	var solving_combinations: Array = []
	for writer: String in choices[0]:
		for workplace: String in choices[1]:
			for sister: String in choices[2]:
				for mail_status: String in choices[3]:
					for tram_status: String in choices[4]:
						var board := job_1_board()
						var words: Array[String] = [writer, workplace, sister, mail_status, tram_status]
						for blank_index in words.size():
							board.pick(blank_index, words[blank_index], full_bank)
						combinations_tried += 1
						var result := board.check()
						if result == DeduceBoard.SOLVED:
							solving_combinations.append(words)
						else:
							assert_str(result).is_equal(DeduceBoard.ONE_IS_WRONG)
	assert_int(combinations_tried).is_equal(2500)
	assert_array(solving_combinations).is_equal([job_1_answers()])


# --- Cycling attempts ---

func test_checking_keeps_the_picks_and_can_be_repeated() -> void:
	var board := job_1_board()
	fill(board, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	assert_str(board.picked_word(0)).is_equal("MEI")
	assert_str(board.picked_word(4)).is_equal("CANCELLED")


func test_changing_answers_between_checks_finds_the_solution() -> void:
	var board := job_1_board()
	# The sharp player's first go: "m." is MEI, and the 21:30 tram really was delayed
	fill(board, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "DELAYED"])
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	# Fixes the tram, still wrong: the signal doesn't say the writer is the problem
	assert_bool(board.pick(4, "CANCELLED", full_bank)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	# Tries a wrong fix elsewhere, still wrong
	assert_bool(board.pick(1, "SALTLIGHT", full_bank)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
	# Puts the place back and reads the ticket
	assert_bool(board.pick(1, "FLOODGATE OPS", full_bank)).is_true()
	assert_bool(board.pick(0, "MIRA", full_bank)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	assert_bool(board.solved).is_true()


func test_many_wrong_checks_never_lock_the_board() -> void:
	var board := job_1_board()
	fill(board, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])
	for attempt in 50:
		assert_str(board.check()).is_equal(DeduceBoard.ONE_IS_WRONG)
		var decoy: String = ["MEI", "KENJI", "OSKAR"][attempt % 3]
		assert_bool(board.pick(0, decoy, full_bank)).is_true()
	assert_bool(board.pick(0, "MIRA", full_bank)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)


func test_clearing_a_blank_makes_the_board_incomplete_again() -> void:
	var board := job_1_board()
	fill(board, ["MEI", "FLOODGATE OPS", "YUKI", "HELD", "CANCELLED"])
	board.clear_blank(0)
	assert_str(board.picked_word(0)).is_empty()
	assert_str(board.check()).is_equal(DeduceBoard.INCOMPLETE)
	assert_bool(board.pick(0, "MIRA", full_bank)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)


func test_a_refused_pick_keeps_the_word_already_there() -> void:
	var board := job_1_board()
	assert_bool(board.pick(0, "MIRA", full_bank)).is_true()
	assert_bool(board.pick(0, "FLOODGATE OPS", full_bank)).is_false()
	assert_str(board.picked_word(0)).is_equal("MIRA")


func test_a_solved_board_stays_solved() -> void:
	var board := job_1_board()
	fill(board, job_1_answers())
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	# The job is ready to tell: the answers can't be changed under it
	assert_bool(board.pick(0, "MEI", full_bank)).is_false()
	board.clear_blank(4)
	assert_array([board.picked_word(0), board.picked_word(4)]).is_equal(["MIRA", "CANCELLED"])
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)
	assert_bool(board.solved).is_true()

func test_no_line_names_an_answer_it_asks_for() -> void:
	var board := DeduceBoard.load_board("res://data/boards/job_1.json")
	for line_text in board.line_texts:
		for blank in board.blanks:
			assert_str(line_text.to_upper()).override_failure_message("'%s' gives away %s" % [line_text, blank.answer]).not_contains(blank.answer)

func test_a_missing_or_broken_board_file_loads_as_null() -> void:
	assert_object(DeduceBoard.load_board("res://data/boards/no_such_job.json")).is_null()

