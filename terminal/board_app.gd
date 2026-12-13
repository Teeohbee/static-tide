class_name BoardApp
extends RefCounted
# The terminal's BOARD app: the open job's deduce board (docs/spec.md, "Words and the board"), laid out like the
# deduce prototype the remake was signed off on. Up and down move between the blanks and a CHECK row; left and
# right, or act, change a blank's word through the bank's words of its kind, with empty in the cycle; act on CHECK
# checks the whole board. A wrong board only says one of its answers is wrong.
#
# Rules only, no nodes: BoardView draws it and TerminalMode feeds it the pad. Every change goes into the job book
# straight away (kept), so the board is as you left it, and solving it is reported through solved for the telling
# (plan row X5).

signal kept
signal solved(job_id: String)

enum Screen { NO_JOB, BOARD }

const TAB_ID := "board"
const EMPTY_BLANK := "______"
const NO_WORDS_YET := "no_words_yet"  # Feedback: the bank has no word of this blank's kind

var progress: Dictionary  # GameState.jobs, shared, so changes land in the save
var bank: Array  # GameState.word_bank, shared
var job_id := ""
var job: Dictionary = {}
var board: DeduceBoard
var screen := Screen.NO_JOB
var row := 0  # A blank's number, or check_row() for CHECK
var feedback := ""  # What the last check said (a DeduceBoard result), NO_WORDS_YET, or ""


func _init(job_progress: Dictionary, bank_entries: Array) -> void:
	progress = job_progress
	bank = bank_entries
	job_id = first_job_in_the_book(progress)
	if job_id == "":
		return
	job = JobBook.load_job(job_id)
	board = JobBook.board(progress, job_id)
	if board != null:
		screen = Screen.BOARD


## The job the board shows: the first one in the book still to be told, by id. One board at a time until jobs
## overlap (Phase 8).
static func first_job_in_the_book(job_progress: Dictionary) -> String:
	for candidate in JobBook.job_ids():
		var state := JobBook.state(job_progress, candidate)
		if state == JobBook.OPEN or state == JobBook.SOLVED:
			return candidate
	return ""


func check_row() -> int:
	return board.blank_count() if board != null else 0


func on_check() -> bool:
	return row == check_row()


func move(step: int) -> void:
	if screen != Screen.BOARD:
		return
	row = clampi(row + step, 0, check_row())


func press_act() -> void:
	if screen != Screen.BOARD:
		return
	if on_check():
		_check()
	else:
		change_word(1)


## Steps the focused blank to the next (or previous) word of its kind in the bank, then to empty, then round.
func change_word(step: int) -> void:
	if screen != Screen.BOARD or on_check() or board.solved:
		return
	var choices: Array[String] = board.choices_for_blank(row, bank)
	if choices.is_empty():
		feedback = NO_WORDS_YET
		return
	var cycle: Array[String] = [DeduceBoard.NO_WORD]
	cycle.append_array(choices)
	var at := maxi(cycle.find(board.picked_word(row)), 0)
	var next_word := cycle[posmod(at + step, cycle.size())]
	if next_word == DeduceBoard.NO_WORD:
		board.clear_blank(row)
	else:
		board.pick(row, next_word, bank)
	feedback = ""
	_keep()


## A line of the board in reading order: plain text, and each blank with its word in it ({"blank": its number}).
func line_parts(line_index: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var pieces := board.line_text(line_index).split(DeduceBoard.BLANK_MARK)
	var blank_numbers := board.blanks_in_line(line_index)
	for piece_index in pieces.size():
		if pieces[piece_index] != "":
			parts.append({"text": pieces[piece_index], "blank": -1})
		if piece_index < blank_numbers.size():
			var word := board.picked_word(blank_numbers[piece_index])
			parts.append({"text": word if word != DeduceBoard.NO_WORD else EMPTY_BLANK,
				"blank": blank_numbers[piece_index]})
	return parts


## The bank's words of one kind, for the list under the board.
func banked_words(kind: String) -> Array[String]:
	var words: Array[String] = []
	for entry: Dictionary in bank:
		if entry.kind == kind:
			words.append(entry.word)
	return words


func _check() -> void:
	var was_solved := board.solved
	feedback = board.check()
	if feedback == DeduceBoard.SOLVED and not was_solved:
		_keep()
		solved.emit(job_id)


func _keep() -> void:
	JobBook.keep_board(progress, job_id, board)
	kept.emit()
