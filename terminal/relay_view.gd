class_name RelayView
extends Control
# Draws the RELAY app (RelayApp) on the terminal's screen: who's on the line, the conversation so far with the
# newest line at the bottom, and the replies on offer with the chosen one marked. A caller with a face shows it
# top right in PortraitKit's feed look (the contact's speaker names it), talking while their lines are on screen. Owns no rules.

const DESIGN := Vector2(1280, 800)
const LEFT := 64.0
const WIDTH := DESIGN.x - LEFT * 2.0
const LINE_SIZE := TerminalStyle.SIZE_BODY + 4
const LINE_GAP := 14.0
const CONVERSATION_TOP := 150.0
const CONVERSATION_BOTTOM := 560.0
const REPLIES_TOP := 600.0
const REPLY_HEIGHT := 40.0
const PORTRAIT_RECT := Rect2(DESIGN.x - LEFT - 112.0, 24.0, 112.0, 112.0)
const COLOURS := {"GREEN": TerminalStyle.GREEN, "AMBER": TerminalStyle.AMBER, "RED": TerminalStyle.RED,
	"TEXT": TerminalStyle.TEXT, "DIM": TerminalStyle.DIM}

var app: RelayApp
var font: Font = load(TerminalStyle.FONT_PATH)
var _time := 0.0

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

# The PortraitKit face a relay contact shows: its speaker's, or "" when the speaker has no face
static func portrait_for(contact: Dictionary) -> String:
	var portrait: String = contact.get("speaker", "")
	return portrait if PortraitKit.has_portrait(portrait) else ""

func _process(delta: float) -> void:
	_time += delta
	if visible and app != null and portrait_for(app.contact_display()) != "":
		queue_redraw()

static func line_text(line: Dictionary) -> String:
	var who: String = line.get("who", "")
	var prefix := "> " if who == RelayRunner.PLAYER else who.to_upper() + ": "
	return prefix + String(line.get("text", ""))

func line_height(text: String) -> float:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDTH, LINE_SIZE).y

func prompts() -> Array:
	match app.screen:
		RelayApp.Screen.READING:
			return [["A", "Go on" if app.can_leave() else "Go on (this call can't be put down)"]]
		RelayApp.Screen.REPLYING:
			return [["D-PAD", "Choose a reply"], ["A", "Send"]]
	return [["B", "Back to the terminal"]]

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), TerminalStyle.BACKGROUND)
	if app == null:
		return
	var contact := app.contact_display()
	var header := "RELAY"
	if not contact.is_empty():
		header += "  //  %s  ·  %s" % [contact.get("caller_id", ""), contact.get("route", "")]
	_draw_portrait(contact)
	var header_width := WIDTH - (PORTRAIT_RECT.size.x + 16.0 if portrait_for(contact) != "" else 0.0)
	draw_string(font, Vector2(LEFT, 72), header, HORIZONTAL_ALIGNMENT_LEFT, header_width, TerminalStyle.SIZE_VALUE,
		COLOURS.get(contact.get("color", ""), TerminalStyle.GREEN))
	if app.screen == RelayApp.Screen.NOTHING_NEW:
		draw_string(font, Vector2(LEFT, CONVERSATION_TOP + 24), "No new messages.", HORIZONTAL_ALIGNMENT_LEFT, WIDTH,
			LINE_SIZE, TerminalStyle.DIM)
	else:
		_draw_conversation()
	if app.screen == RelayApp.Screen.REPLYING:
		_draw_replies()
	prompt_bar.set_prompts(prompts())

func _draw_portrait(contact: Dictionary) -> void:
	var portrait := portrait_for(contact)
	if portrait == "":
		return
	var colour: Color = COLOURS.get(contact.get("color", ""), TerminalStyle.GREEN)
	var talking := app.screen == RelayApp.Screen.READING
	draw_rect(PORTRAIT_RECT, TerminalStyle.PANEL)
	PortraitKit.draw(self, PortraitKit.commands(portrait, PortraitKit.Look.FEED, colour, PORTRAIT_RECT, _time, talking))
	draw_rect(PORTRAIT_RECT, colour, false, 1.0)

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
