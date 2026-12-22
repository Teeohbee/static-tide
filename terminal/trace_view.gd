class_name TraceView
extends Control
# Draws the Signal trace app (TraceApp) on the terminal's screen: the winch line as an oscilloscope trace from the
# winch head down to the record, load as the bar on the winch head and the trace's wobble, an incoming hit as an
# amber packet climbing the line (its distance to the winch is the time to impact). Between hauls it shows the
# landing card, and the night's end. Ported from Deadcast's HaulView without its hex block, which decoded words
# as the record rose; that can come back once records carry their text. Owns no rules.

const DESIGN := Vector2(1280, 800)
const X := 760.0  # The line hangs right of centre, leaving the left column for text
const TOP := 150.0
const DOCK := TOP + 70.0
const BOTTOM := DESIGN.y - 90.0
const LEFT := 64.0
const LEFT_COLUMN_WIDTH := 420.0
const HIT_FLASH_SECONDS := 0.35
const STATUS_SIZE := TerminalStyle.SIZE_BODY + 2
const STATUS_GAP := 16.0
const OUTCOME_TEXT := {
	HaulSim.CLEAN: "CLEAN HAUL",
	HaulSim.MESSY: "MESSY HAUL: SOME WORDS SCRAMBLED",
	HaulSim.SNAP: "LINE SNAPPED: RECORD LOST",
}

var app: TraceApp
var time := 0.0
var since_hit := 9.0  # Seconds since the last hit landed, for the flash
var font: Font = load(TerminalStyle.FONT_PATH)
var feed: Texture2D  # CAM 02, the rig on the stern, or null (no picture, just the frame)
const FEED_RECT := Rect2(LEFT, 440, LEFT_COLUMN_WIDTH, 262)
const FEED_SIZE := Vector2i(448, 280)  # The camera's picture, scaled into FEED_RECT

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

const AMBER_AT := 60.0  # Line load where the winch turns amber: let go
const REARM_BELOW := 45.0  # The tick sounds again only once the load has truly dropped, not on every pump

var _warn_armed := true

# Whether this frame's load sounds the tick, and whether it's armed for the next
static func amber_tick(armed: bool, load_now: float) -> Array:
	if armed and load_now >= AMBER_AT:
		return [true, false]
	return [false, armed or load_now < REARM_BELOW]

func advance(delta: float) -> void:
	time += delta
	since_hit += delta
	if app != null and app.dive != null and app.screen == TraceApp.Screen.HAULING:
		var tick := amber_tick(_warn_armed, app.dive.haul.line_load)
		if tick[0]:
			Audio.play_cue("strain_warn")
		_warn_armed = tick[1]
	else:
		_warn_armed = true
	if app != null and "hit" in app.last_events:
		since_hit = 0.0
	queue_redraw()

static func payload_y(haul: HaulSim) -> float:
	return BOTTOM - haul.progress() * (BOTTOM - DOCK)

static func load_colour(haul: HaulSim) -> Color:
	if haul.line_load >= haul.red_zone:
		return TerminalStyle.RED
	if haul.line_load >= AMBER_AT:
		return TerminalStyle.AMBER
	return TerminalStyle.GREEN

# What the left column tells the player right now
func status_lines() -> Array[String]:
	var lines: Array[String] = []
	match app.screen:
		TraceApp.Screen.READY:
			lines.append("HAUL %d OF %d" % [app.dive.hauls_tonight - app.dive.hauls_left() + 1, app.dive.hauls_tonight])
			if app.dive.landings.is_empty():
				var mood := DiveSession.site_mood(app.dive.site)
				if mood != "":
					lines.append(mood)  # Sets the scene before the night's first haul
			lines.append("Start the winch, hold to haul, let go on amber.")
		TraceApp.Screen.HAULING:
			var haul := app.dive.haul
			lines.append("SIGNAL: " + TraceApp.signal_reading(app.dive.record_coming_up()))
			if haul.line_load >= haul.red_zone:
				lines.append("IN THE RED. LET GO.")
			elif haul.telling():
				lines.append("HIT INCOMING. LET GO.")
			else:
				lines.append("Haul.")
		TraceApp.Screen.SURFACING:
			lines.append("SOMETHING'S UP.")
		TraceApp.Screen.LANDED:
			var landing := app.last_landing
			if not landing.lost and app.last_record().has("text"):
				lines.append(String(app.last_record().title).to_upper())
			if not landing.lost:
				lines.append_array(TraceApp.landing_text_lines(landing, app.last_record()))
			lines.append(OUTCOME_TEXT.get(landing.outcome, ""))
			if not landing.lost:
				if app.last_record().has("hex_says"):
					lines.append("HEX: " + String(app.last_record().hex_says))
				if int(landing.credits) > 0:
					lines.append("SALVAGE: Hex pays %d cr" % landing.credits)
		TraceApp.Screen.NIGHT_OVER:
			lines.append("TONIGHT'S DIVE IS DONE.")
			lines.append("Sleep in the cabin to see the morning.")
	return lines

func prompts() -> Array:
	match app.screen:
		TraceApp.Screen.READY:
			return [["A", "Start the winch"], ["B", "Back to the terminal"]]
		TraceApp.Screen.HAULING:
			return [["A", "Hold to haul"]]
		TraceApp.Screen.SURFACING:
			return []
		TraceApp.Screen.LANDED:
			return [["A", "Go on"]]
	return [["B", "Back to the terminal"]]

# How tall a status line is once wrapped to the left column, so the next one starts below it
func status_line_height(line: String) -> float:
	return font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, LEFT_COLUMN_WIDTH, STATUS_SIZE).y

func _text(text: String, at: Vector2, colour: Color, font_size: int, width := -1.0) -> void:
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, colour)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), TerminalStyle.BACKGROUND)
	if app == null:
		return
	prompt_bar.set_prompts(prompts())
	var grid := Color(TerminalStyle.BORDER, 0.6)
	for grid_x in range(0, int(DESIGN.x), 64):
		draw_line(Vector2(grid_x, 0), Vector2(grid_x, DESIGN.y), grid)
	for grid_y in range(0, int(DESIGN.y), 64):
		draw_line(Vector2(0, grid_y), Vector2(DESIGN.x, grid_y), grid)
	_text("SIGNAL TRACE  //  " + FishDb.SPOT_NAMES.get(app.dive.site, app.dive.site).to_upper(), Vector2(LEFT, 64),
		TerminalStyle.GREEN, TerminalStyle.SIZE_VALUE)
	var baseline := 120.0
	var first := true
	for line in status_lines():
		_text(line, Vector2(LEFT, baseline), TerminalStyle.TEXT if first else TerminalStyle.DIM, STATUS_SIZE, LEFT_COLUMN_WIDTH)
		baseline += status_line_height(line) + STATUS_GAP
		first = false
	if app.screen in [TraceApp.Screen.READY, TraceApp.Screen.HAULING, TraceApp.Screen.SURFACING]:
		_draw_feed()
	if app.screen == TraceApp.Screen.HAULING:
		var haul := app.dive.haul
		var held := app.holding
		_draw_winch_head(haul)
		_draw_trace(haul, held)
		_draw_packet(haul)
		_draw_payload(haul)

# A security-camera look onto the stern: the picture a touch green, scanlines, a caption and a blinking REC
func _draw_feed() -> void:
	var rect := FEED_RECT
	draw_rect(rect, TerminalStyle.PANEL)
	if feed != null:
		draw_texture_rect(feed, rect, false, Color(0.8, 1.0, 0.85))
	for y in range(int(rect.position.y), int(rect.end.y), 3):
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, 0.18))
	draw_rect(rect, TerminalStyle.BORDER, false, 1.0)
	draw_string(font, rect.position + Vector2(0, -10), "CAM 02  //  RIG", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x,
		TerminalStyle.SIZE_AMBIENT, TerminalStyle.DIM)
	if fmod(time, 1.0) < 0.6:
		draw_circle(rect.position + Vector2(18, 18), 5.0, TerminalStyle.RED)
		draw_string(font, rect.position + Vector2(30, 23), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, TerminalStyle.SIZE_AMBIENT,
			TerminalStyle.RED)

func _draw_winch_head(haul: HaulSim) -> void:
	var bar_x := X - 198.0
	var bar_width := 396.0
	draw_rect(Rect2(X - 200, TOP - 60, 400, 40), TerminalStyle.PANEL)
	draw_rect(Rect2(X - 200, TOP - 60, 400, 40), TerminalStyle.BORDER, false, 1.0)
	draw_rect(Rect2(bar_x, TOP - 58, bar_width * haul.line_load / 100.0, 36), load_colour(haul))
	var red_from := bar_width * haul.red_zone / 100.0
	draw_rect(Rect2(bar_x + red_from, TOP - 58, bar_width - red_from, 36), Color(TerminalStyle.RED, 0.25))
	var notch := bar_x + bar_width * AMBER_AT / 100.0  # Where amber starts, as a shape as well as a colour
	draw_colored_polygon(PackedVector2Array([Vector2(notch - 7, TOP - 68), Vector2(notch + 7, TOP - 68), Vector2(notch, TOP - 58)]), TerminalStyle.AMBER)
	draw_line(Vector2(notch, TOP - 58), Vector2(notch, TOP - 22), Color(TerminalStyle.AMBER, 0.8), 2.0)
	var label := "WINCH  %d%%" % roundi(haul.line_load)
	var label_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var label_at := Vector2(X - label_width / 2.0, TOP - 32)
	draw_string_outline(font, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, TerminalStyle.BACKGROUND)
	draw_string(font, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, TerminalStyle.TEXT)

func _draw_trace(haul: HaulSim, held: bool) -> void:
	var record_y := payload_y(haul)
	var amplitude := 1.5 + pow(haul.line_load / 100.0, 2.0) * 18.0 + maxf(0.0, HIT_FLASH_SECONDS - since_hit) * 90.0
	var points := PackedVector2Array()
	var line_y := TOP - 20.0
	while line_y <= record_y - 26.0:
		var wobble := sin(line_y * 0.13 + time * (38.0 if held else 10.0)) * amplitude * (0.6 + 0.4 * sin(line_y * 0.031 + time * 3.0))
		points.append(Vector2(X + wobble, line_y))
		line_y += 3.0
	if points.size() >= 2:
		var in_the_red := haul.line_load >= haul.red_zone
		draw_polyline(points, TerminalStyle.TEXT if in_the_red and sin(time * 40.0) > 0.0 else load_colour(haul), 3.0)

func _draw_packet(haul: HaulSim) -> void:
	var progress := haul.tell_progress()
	if progress < 0.0:
		return
	var record_y := payload_y(haul)
	var packet_y := record_y - 26.0 + (TOP - 20.0 - (record_y - 26.0)) * progress
	draw_line(Vector2(X, packet_y + 16), Vector2(X, record_y - 26), Color(TerminalStyle.AMBER, 0.4), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(X, packet_y - 16), Vector2(X + 16, packet_y),
		Vector2(X, packet_y + 16), Vector2(X - 16, packet_y)]), TerminalStyle.AMBER)
	_text("%.1fs" % (haul.next_hit - haul.elapsed), Vector2(X + 28, packet_y + 8), TerminalStyle.AMBER, 24)

func _draw_payload(haul: HaulSim) -> void:
	var record_y := payload_y(haul)
	var edge := TerminalStyle.GREEN
	if since_hit < 0.25:
		edge = TerminalStyle.RED
	elif haul.telling():
		edge = TerminalStyle.AMBER
	draw_rect(Rect2(X - 60, record_y - 26, 120, 52), TerminalStyle.PANEL)
	draw_rect(Rect2(X - 60, record_y - 26, 120, 52), edge, false, 2.0)
	_text("[ ? ]", Vector2(X - 36, record_y + 10), TerminalStyle.TEXT, 26)
	_text("%dft" % roundi(haul.depth), Vector2(X + 76, record_y + 8), TerminalStyle.DIM, 22)
