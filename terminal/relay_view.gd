class_name RelayView
extends Control
# Draws the RELAY app (RelayApp) on the terminal's screen: who's on the line, the conversation so far with the
# newest line at the bottom, and the replies on offer with the chosen one marked. Owns no rules.

const DESIGN := Vector2(1280, 800)
const LEFT := 64.0
const WIDTH := DESIGN.x - LEFT * 2.0
const LINE_SIZE := TerminalStyle.SIZE_BODY + 4
const LINE_GAP := 14.0
const CONVERSATION_TOP := 150.0
const CONVERSATION_BOTTOM := 560.0
const REPLIES_TOP := 600.0
const REPLY_HEIGHT := 40.0
const COLOURS := {"GREEN": TerminalStyle.GREEN, "AMBER": TerminalStyle.AMBER, "RED": TerminalStyle.RED,
	"TEXT": TerminalStyle.TEXT, "DIM": TerminalStyle.DIM}

var app: RelayApp
var font: Font = load(TerminalStyle.FONT_PATH)

func _init() -> void:
	size = DESIGN
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func line_text(line: Dictionary) -> String:
	var who: String = line.get("who", "")
	var prefix := "> " if who == RelayRunner.PLAYER else who.to_upper() + ": "
	return prefix + String(line.get("text", ""))

func line_height(text: String) -> float:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, LINE_SIZE).y

func hint() -> String:
	match app.screen:
		RelayApp.Screen.READING:
			return "A: go on" + ("" if app.can_leave() else "   (this call can't be put down)")
		RelayApp.Screen.REPLYING:
			return "Up/down: choose a reply   A: send"
	return "B: back to the terminal"

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), TerminalStyle.BACKGROUND)
	if app == null:
		return
	var contact := app.contact_display()
	var header := "RELAY"
	if not contact.is_empty():
		header += "  //  %s  ·  %s" % [contact.get("caller_id", ""), contact.get("route", "")]
	draw_string(font, Vector2(LEFT, 72), header, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_VALUE,
		COLOURS.get(contact.get("color", ""), TerminalStyle.GREEN))
	if app.screen == RelayApp.Screen.NOTHING_NEW:
		draw_string(font, Vector2(LEFT, CONVERSATION_TOP + 24), "No new messages.", HORIZONTAL_ALIGNMENT_LEFT, WIDTH,
			LINE_SIZE, TerminalStyle.DIM)
	else:
		_draw_conversation()
	if app.screen == RelayApp.Screen.REPLYING:
		_draw_replies()
	draw_string(font, Vector2(LEFT, DESIGN.y - 48), hint(), HORIZONTAL_ALIGNMENT_LEFT, WIDTH, TerminalStyle.SIZE_BODY,
		TerminalStyle.DIM)

# Newest at the bottom: lay lines out upwards from the bottom until the space runs out
func _draw_conversation() -> void:
	var baseline := CONVERSATION_BOTTOM
	for index in range(app.lines.size() - 1, -1, -1):
		var line: Dictionary = app.lines[index]
		var text := line_text(line)
		var height := line_height(text)
		if baseline - height < CONVERSATION_TOP:
			break
		var colour := TerminalStyle.GREEN if line.get("who", "") == RelayRunner.PLAYER else TerminalStyle.TEXT
		if line.get("attachment", false):
			colour = TerminalStyle.AMBER
		draw_multiline_string(font, Vector2(LEFT, baseline - height + LINE_SIZE), text, HORIZONTAL_ALIGNMENT_LEFT,
			WIDTH, LINE_SIZE, -1, colour)
		baseline -= height + LINE_GAP

func _draw_replies() -> void:
	for index in app.options.size():
		var top := REPLIES_TOP + index * REPLY_HEIGHT
		var chosen := index == app.selected
		if chosen:
			draw_rect(Rect2(LEFT - 12, top, WIDTH + 24, REPLY_HEIGHT - 6), TerminalStyle.PANEL)
			draw_rect(Rect2(LEFT - 12, top, WIDTH + 24, REPLY_HEIGHT - 6), TerminalStyle.GREEN, false, 1.0)
		draw_string(font, Vector2(LEFT, top + 26), ("> " if chosen else "  ") + app.options[index],
			HORIZONTAL_ALIGNMENT_LEFT, WIDTH, LINE_SIZE, TerminalStyle.TEXT if chosen else TerminalStyle.DIM)
