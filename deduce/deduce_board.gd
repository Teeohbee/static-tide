class_name DeduceBoard
extends RefCounted
# A job's board: fill-in sentences whose blanks are answered with words from the bank and checked as a batch.
# The rules only, with no nodes, so tests can play a board headless. The board app (plan row X3) draws it.
#
# A wrong check says only "one of these is wrong": never which blank, and never how many. The player changes
# answers and checks again as often as they like; there is no fail state. Once a check comes back solved the
# board keeps its answers, ready for the telling.
#
# Boards are data, one file per job in data/boards/. Each line is a sentence with a "___" per blank, and each
# blank has the kind of word it asks for and its answer. A blank's decoys are in the file too, for data checks;
# the board itself never reads them, because the decoys on offer are whatever the bank holds.
#
# The bank is passed in as an Array of entries, {"word": "MIRA", "kind": "name"}, so the board doesn't care
# where the words come from (the WordBank is plan row X1). The bank grows night by night, so it's passed to
# each call rather than kept.

const BLANK_MARK := "___"
const KINDS: Array[String] = ["name", "place", "status", "thing"]

# What a check says
const SOLVED := "solved"
const ONE_IS_WRONG := "one_is_wrong"  # The board says this whether one blank or every blank is wrong
const INCOMPLETE := "incomplete"  # A blank is empty, so nothing was checked

const NO_WORD := ""


class Blank extends RefCounted:
	var kind: String
	var answer: String
	var line_index: int

	func _init(blank_kind: String, blank_answer: String, blank_line_index: int) -> void:
		kind = blank_kind
		answer = blank_answer
		line_index = blank_line_index


var job: String
var line_texts: Array[String] = []
var blanks: Array[Blank] = []  # Every blank on the board in reading order, numbered across lines
var picked_words: Array[String] = []  # The word in each blank, or NO_WORD
var solved := false


# The board in a JSON file, or null (with an error) if the file is missing or isn't a board
static func load_board(path: String) -> DeduceBoard:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.has("job") or not parsed.has("lines"):
		push_error("DeduceBoard: %s is missing or isn't a board" % path)
		return null
	return DeduceBoard.new(parsed)


func _init(board_data: Dictionary) -> void:
	job = board_data.job
	for line_index: int in board_data.lines.size():
		var line: Dictionary = board_data.lines[line_index]
		line_texts.append(line.text)
		for blank_data: Dictionary in line.blanks:
			blanks.append(Blank.new(blank_data.kind, blank_data.answer, line_index))
			picked_words.append(NO_WORD)


func line_count() -> int:
	return line_texts.size()


## The sentence with a BLANK_MARK where each of its blanks goes.
func line_text(line_index: int) -> String:
	return line_texts[line_index]


## The numbers of the blanks in one line, left to right.
func blanks_in_line(line_index: int) -> Array[int]:
	var blank_indices: Array[int] = []
	for blank_index in blanks.size():
		if blanks[blank_index].line_index == line_index:
			blank_indices.append(blank_index)
	return blank_indices


func blank_count() -> int:
	return blanks.size()


func blank_kind(blank_index: int) -> String:
	return blanks[blank_index].kind


## The bank's words a blank can take: those of the kind it asks for, in bank order.
func choices_for_blank(blank_index: int, bank_words: Array) -> Array[String]:
	var choices: Array[String] = []
	if not has_blank(blank_index):
		return choices
	for entry: Dictionary in bank_words:
		if entry.kind == blanks[blank_index].kind:
			choices.append(entry.word)
	return choices


## Puts a word in a blank, replacing what was there. Refused, and nothing changes, if the word isn't one of the
## blank's choices or the board is already solved.
func pick(blank_index: int, word: String, bank_words: Array) -> bool:
	if solved:
		return false
	if not choices_for_blank(blank_index, bank_words).has(word):
		return false
	picked_words[blank_index] = word
	return true


func clear_blank(blank_index: int) -> void:
	if solved or not has_blank(blank_index):
		return
	picked_words[blank_index] = NO_WORD


func picked_word(blank_index: int) -> String:
	if not has_blank(blank_index):
		return NO_WORD
	return picked_words[blank_index]


func is_complete() -> bool:
	return not picked_words.has(NO_WORD)


## Checks every blank at once. The answers stay where they are, so the player can change some and check again.
func check() -> String:
	if solved:
		return SOLVED
	if not is_complete():
		return INCOMPLETE
	for blank_index in blanks.size():
		if picked_words[blank_index] != blanks[blank_index].answer:
			return ONE_IS_WRONG
	solved = true
	return SOLVED


func has_blank(blank_index: int) -> bool:
	return blank_index >= 0 and blank_index < blanks.size()
