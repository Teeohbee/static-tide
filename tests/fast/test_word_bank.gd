extends GdUnitTestSuite
# The word bank's gathering rules (plan Q1): a landed record's underlined words go in, tagged with their kind; a
# messy haul keeps its redacted words out until a later haul at that site lands them; a snapped line adds nothing.
# The bank is one list shared by every job, so lore words turn up as decoys on later boards.

const KINDS_PATH := "res://data/word_kinds.json"
const SITES_PATH := "res://data/dive_sites.json"
const JOB_1_BOARD_PATH := "res://data/boards/job_1.json"

var kinds := {"MIRA": "name", "MEI": "name", "HELD": "status", "PASSED": "status", "SLUICE": "thing",
	"PIER 4": "place"}


func landing(record_id: String, outcome: String, words: Array, redacted: Array = []) -> Dictionary:
	return {"record_id": record_id, "kind": "job", "outcome": outcome, "words": words, "redacted": redacted,
		"credits": 0, "lost": outcome == HaulSim.SNAP}


func test_a_clean_landing_adds_every_underlined_word_with_its_kind_and_source() -> void:
	var entries: Array = []
	var added := WordBank.add_landing(entries, landing("letter", HaulSim.CLEAN, ["SLUICE", "PIER 4"]), kinds)
	assert_array(added).is_equal(["SLUICE", "PIER 4"])
	assert_array(entries).is_equal([
		{"word": "SLUICE", "kind": "thing", "source": "letter"},
		{"word": "PIER 4", "kind": "place", "source": "letter"},
	])


func test_a_messy_landing_adds_only_the_words_that_are_not_redacted() -> void:
	var entries: Array = []
	WordBank.add_landing(entries, landing("filter_log", HaulSim.MESSY, ["HELD"], ["PASSED"]), kinds)
	assert_bool(WordBank.has_word(entries, "HELD")).is_true()
	assert_bool(WordBank.has_word(entries, "PASSED")).is_false()


func test_a_later_haul_that_lands_a_redacted_word_adds_it() -> void:
	var entries: Array = []
	WordBank.add_landing(entries, landing("filter_log", HaulSim.MESSY, ["HELD"], ["PASSED"]), kinds)
	var added := WordBank.add_landing(entries, landing("filter_log", HaulSim.CLEAN, ["HELD", "PASSED"]), kinds)
	assert_array(added).is_equal(["PASSED"])
	assert_int(entries.size()).is_equal(2)


func test_a_snapped_line_adds_nothing() -> void:
	var entries: Array = []
	var lost := landing("letter", HaulSim.SNAP, [])
	assert_array(WordBank.add_landing(entries, lost, kinds)).is_empty()
	assert_array(entries).is_empty()


func test_a_word_already_banked_from_another_record_keeps_its_first_source() -> void:
	var entries: Array = []
	WordBank.add_landing(entries, landing("letter", HaulSim.CLEAN, ["SLUICE"]), kinds)
	WordBank.add_landing(entries, landing("roster", HaulSim.CLEAN, ["SLUICE", "MEI"]), kinds)
	assert_array(entries).is_equal([
		{"word": "SLUICE", "kind": "thing", "source": "letter"},
		{"word": "MEI", "kind": "name", "source": "roster"},
	])


func test_a_word_with_no_kind_is_left_out() -> void:
	var entries: Array = []
	var added := WordBank.add_landing(entries, landing("letter", HaulSim.CLEAN, ["SLUICE", "UNHEARD OF"]), kinds)
	assert_array(added).is_equal(["SLUICE"])


func test_a_board_can_be_answered_from_the_bank() -> void:
	var entries: Array = []
	WordBank.add_landing(entries, landing("roster", HaulSim.CLEAN, ["MEI", "SLUICE"]), kinds)
	WordBank.add_landing(entries, landing("ticket", HaulSim.CLEAN, ["MIRA", "HELD"]), kinds)
	var board := DeduceBoard.new({"job": "test", "lines": [
		{"text": "From ___, who ___ it.", "blanks": [
			{"kind": "name", "answer": "MIRA", "decoys": []},
			{"kind": "status", "answer": "HELD", "decoys": []},
		]},
	]})
	assert_array(board.choices_for_blank(0, entries)).is_equal(["MEI", "MIRA"])
	assert_bool(board.pick(0, "MIRA", entries)).is_true()
	assert_bool(board.pick(1, "HELD", entries)).is_true()
	assert_str(board.check()).is_equal(DeduceBoard.SOLVED)


# Data checks: every underlined word a site can land has a kind, and the kinds agree with the boards

func test_every_word_a_site_can_land_has_a_kind() -> void:
	var word_kinds := WordBank.load_kinds(KINDS_PATH)
	var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SITES_PATH))
	for site_id: String in sites:
		if site_id.begins_with("_"):
			continue
		for record: Dictionary in sites[site_id]:
			for word: String in record.words:
				assert_bool(word_kinds.has(word)).override_failure_message(
					"%s in %s has no kind in %s" % [word, record.id, KINDS_PATH]).is_true()


func test_every_kind_is_one_a_board_can_ask_for() -> void:
	var word_kinds := WordBank.load_kinds(KINDS_PATH)
	for word: String in word_kinds:
		assert_bool(word_kinds[word] in DeduceBoard.KINDS).override_failure_message(
			"%s has kind %s" % [word, word_kinds[word]]).is_true()


func test_job_1s_answers_and_decoys_have_the_kind_of_their_blank() -> void:
	var word_kinds := WordBank.load_kinds(KINDS_PATH)
	var board: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JOB_1_BOARD_PATH))
	for line: Dictionary in board.lines:
		for blank: Dictionary in line.blanks:
			for word: String in [blank.answer] + blank.decoys:
				assert_str(word_kinds.get(word, "")).override_failure_message(
					"%s should be a %s" % [word, blank.kind]).is_equal(blank.kind)
