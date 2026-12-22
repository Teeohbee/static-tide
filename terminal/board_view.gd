class_name BoardView
extends Control
# Draws the BOARD app (BoardApp) on the terminal's screen, after the deduce prototype: the job and who asked, the
# board's lines with each blank's word boxed in, a CHECK row, what the last check said, and the bank's words by
# kind underneath. The focused blank or CHECK is bright green; everything else is dim. Owns no rules.

const DESIGN := Vector2(1280, 800)
const LEFT := 64.0
const WIDTH := DESIGN.x - LEFT * 2.0
const LINE_SIZE := TerminalStyle.SIZE_VALUE
const LINES_TOP := 170.0
const LINE_STEP := 64.0
const BLANK_PADDING := 10.0
const BANK_TOP := 560.0
const KIND_LABELS := {"name": "NAMES", "place": "PLACES", "status": "WHAT HAPPENED", "thing": "THINGS"}
const FEEDBACK_TEXT := {
	DeduceBoard.INCOMPLETE: "Fill every blank before checking.",
	DeduceBoard.ONE_IS_WRONG: "One of these is wrong.",
	DeduceBoard.SOLVED: "That's it. Tell them what happened.",
	BoardApp.NO_WORDS_YET: "Nothing in the bank fits this blank yet. Haul more records.",
}

var app: BoardApp
var font: Font = load(TerminalStyle.FONT_PATH)


func _init() -> void:
	size = DESIGN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_prompt_bar()

var prompt_bar: PromptBar

func _add_prompt_bar() -> void:
	prompt_bar = PromptBar.new()
	prompt_bar.align = HORIZONTAL_ALIGNMENT_LEFT
	prompt_bar.font_size = TerminalStyle.SIZE_BODY + 2
	prompt_bar.color = TerminalStyle.TEXT
	prompt_bar.position = Vector2(LEFT, DESIGN.y - 70)
	prompt_bar.size = Vector2(DESIGN.x - 2 * LEFT, 40)
	add_child(prompt_bar)


func prompts() -> Array:
	if app.screen == BoardApp.Screen.NO_JOB:
		return [["B", "Back to the terminal"]]
	if app.on_job():
		return [["← →", "Change the job"], ["D-PAD", "Move"], ["Y", "Records"], ["B", "Back"]]
	if app.board.solved:
		return [["Y", "Records"], ["B", "Back to the terminal"]]
	if app.on_check():
		return [["D-PAD", "Move"], ["A", "Check the board"], ["Y", "Records"], ["B", "Back"]]
	return [["D-PAD", "Move"], ["← →", "Change the word"], ["Y", "Records"], ["B", "Back"]]


static func feedback_colour(feedback: String) -> Color:
	match feedback:
		DeduceBoard.SOLVED:
			return TerminalStyle.GREEN
		DeduceBoard.ONE_IS_WRONG:
			return TerminalStyle.RED
	return TerminalStyle.AMBER


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), TerminalStyle.BACKGROUND)
	if app == null:
		return
	if app.screen == BoardApp.Screen.NO_JOB:
		_draw_header("BOARD")
		draw_string(font, Vector2(LEFT, LINES_TOP), "No jobs in the book. Haul something worth reading.",
			HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_BODY + 4, TerminalStyle.DIM)
	else:
		_draw_header("BOARD  //  %s  ·  FOR %s" % [String(app.job.get("title", "")).to_upper(),
			String(app.job.get("client", "")).to_upper()])
		_draw_job_count()
		_draw_lines()
		_draw_check_row()
		_draw_bank()
	prompt_bar.set_prompts(prompts())


func _draw_header(text: String) -> void:
	draw_string(font, Vector2(LEFT, 72), text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_VALUE,
		TerminalStyle.GREEN)
	draw_line(Vector2(LEFT, 92), Vector2(LEFT + WIDTH, 92), TerminalStyle.BORDER, 1.0)


func _draw_job_count() -> void:
	var jobs := app.open_jobs()
	if jobs.size() < 2:
		return
	var text := "< JOB %d OF %d >" % [jobs.find(app.job_id) + 1, jobs.size()]
	draw_string(font, Vector2(LEFT, 124), text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_BODY,
		TerminalStyle.GREEN if app.on_job() else TerminalStyle.DIM)


# Each line left to right in pieces, so a blank can be boxed and coloured on its own
func _draw_lines() -> void:
	for line_index in app.board.line_count():
		var baseline := LINES_TOP + line_index * LINE_STEP
		var x := LEFT
		for part: Dictionary in app.line_parts(line_index):
			var text: String = part.text
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE).x
			if part.blank == -1:
				draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE, TerminalStyle.TEXT)
				x += width
				continue
			var focused: bool = part.blank == app.row and not app.board.solved
			var box := Rect2(x, baseline - LINE_SIZE - 4, width + BLANK_PADDING * 2.0, LINE_SIZE + 14)
			draw_rect(box, TerminalStyle.PANEL)
			draw_rect(box, TerminalStyle.GREEN if focused else TerminalStyle.BORDER, false, 2.0 if focused else 1.0)
			var colour := TerminalStyle.GREEN if focused or app.board.solved else TerminalStyle.TEXT
			if text == BoardApp.EMPTY_BLANK:
				colour = TerminalStyle.GREEN if focused else TerminalStyle.DIM
			draw_string(font, Vector2(x + BLANK_PADDING, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE, colour)
			if focused:
				var kind_label: String = KIND_LABELS.get(app.board.blank_kind(part.blank), "")
				draw_string(font, Vector2(x + BLANK_PADDING, baseline + 26), "< %s >" % kind_label.to_lower(),
					HORIZONTAL_ALIGNMENT_LEFT, -1, TerminalStyle.SIZE_AMBIENT, TerminalStyle.DIM)
			x += box.size.x


func _draw_check_row() -> void:
	var top := LINES_TOP + app.board.line_count() * LINE_STEP
	var focused := app.on_check() and not app.board.solved
	var label := "[ CHECK THE BOARD ]"
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE).x + BLANK_PADDING * 2.0
	var box := Rect2(LEFT, top - LINE_SIZE - 4, width, LINE_SIZE + 14)
	if focused:
		draw_rect(box, TerminalStyle.PANEL)
		draw_rect(box, TerminalStyle.GREEN, false, 2.0)
	draw_string(font, Vector2(LEFT + BLANK_PADDING, top), label, HORIZONTAL_ALIGNMENT_LEFT, -1, LINE_SIZE,
		TerminalStyle.GREEN if focused else TerminalStyle.DIM)
	if app.feedback != "":
		draw_string(font, Vector2(LEFT + width + 24, top), FEEDBACK_TEXT.get(app.feedback, ""), HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH - width - 24, TerminalStyle.SIZE_BODY + 2, feedback_colour(app.feedback))


func _draw_bank() -> void:
	draw_line(Vector2(LEFT, BANK_TOP - 28), Vector2(LEFT + WIDTH, BANK_TOP - 28), TerminalStyle.BORDER, 1.0)
	var baseline := BANK_TOP
	for kind in DeduceBoard.KINDS:
		var words := app.banked_words(kind)
		var text := "%-14s %s" % [KIND_LABELS[kind], "  ".join(words) if not words.is_empty() else "-"]
		draw_string(font, Vector2(LEFT, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_BODY,
			TerminalStyle.TEXT if not words.is_empty() else TerminalStyle.DIM)
		baseline += 30
