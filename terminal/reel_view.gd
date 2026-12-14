class_name ReelView
extends Control
# Draws the REEL app (ReelApp) on the terminal's screen, as instruments in the terminal's look: the spot and the
# bait up top; a power gauge while charging; the float's readout while waiting; BITE while it bites; and while
# reeling, the line tension as a bar with its red zone, the line out as a tape with the fish on it, and an arrow
# for which way it runs. A catch shows as a card until act. The right column is the camera on the float (Q5c's
# picture-in-picture): the ward renders it and hands the texture over, so the terminal draws no 3D of its own.
# Owns no rules.

const DESIGN := Vector2(1280, 800)
const LEFT := 64.0
const COLUMN_WIDTH := 640.0
const GAUGE_TOP := 300.0
const GAUGE_HEIGHT := 28.0
const RED_ZONE := 0.8  # Tension past this is close to snapping
const STATUS_SIZE := TerminalStyle.SIZE_BODY + 2
const FEED_SIZE := Vector2i(448, 280)
const FEED_AT := Vector2(768, 130)

var app: ReelApp
var time := 0.0
var font: Font = load(TerminalStyle.FONT_PATH)
var feed: Texture2D  # The camera on the float, or null (no picture, just the frame)

func _init() -> void:
	size = DESIGN
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func advance(delta: float) -> void:
	time += delta
	queue_redraw()

static func tension_colour(tension: float) -> Color:
	if tension >= RED_ZONE:
		return TerminalStyle.RED
	if tension >= 0.55:
		return TerminalStyle.AMBER
	return TerminalStyle.GREEN

# What the instruments say in words, top to bottom
func status_lines() -> Array[String]:
	var lines: Array[String] = []
	match app.screen:
		ReelApp.Screen.NO_SPOT:
			lines.append("NO FISHING SPOT HERE.")
			lines.append("Sail into a glowing ring on the water and press A to fish there.")
		ReelApp.Screen.LANDED:
			var landed: Dictionary = app.last_catch
			var fish: Dictionary = landed.fish
			var result: Dictionary = landed.result
			var tag := "NEW ENTRY" if result.get("is_new", false) else ("NEW RECORD" if result.get("record", false) else "LOGGED")
			lines.append("CAUGHT: %s  //  %s" % [String(fish.name).to_upper(), tag])
			lines.append("%.2f KG  %s" % [landed.weight, FishDb.star_text(int(result.get("stars", 0)))])
			if landed.get("released", false):
				lines.append("The cooler's full, so it goes back in the canal.")
			elif fish.value == 0:
				lines.append("You let it swim away.")
			else:
				lines.append("Worth %d CR at Rui's." % GameState.sale_price({"id": fish.id, "weight": landed.weight}))
			lines.append("A: cast again.")
		ReelApp.Screen.CASTING:
			var session := app.session
			match session.state:
				FishingSession.State.CHARGING:
					lines.append("CHARGING" if session.power > 0.0 else "READY TO CAST")
					lines.append("Hold A to charge, let go to cast.")
				FishingSession.State.FLYING:
					lines.append("CASTING")
				FishingSession.State.WAITING:
					lines.append("FLOAT OUT  //  %.0f M" % session.cast_distance)
					lines.append("Wait for the bite. A too soon pulls it in.")
				FishingSession.State.BITE:
					lines.append("BITE! PRESS A")
				FishingSession.State.REELING:
					var what := "SOMETHING" if Upgrades.sonar(GameState.upgrades) < 1 else String(session.fish.get("name", "SOMETHING")).to_upper()
					lines.append("ON THE LINE: " + what)
					if session.tension >= RED_ZONE:
						lines.append("IN THE RED. EASE OFF.")
					else:
						lines.append("RT or A to reel. Push the stick against its run.")
			if app.message != "":
				lines.append(app.message)
	return lines

func hint() -> String:
	if app.screen == ReelApp.Screen.CASTING and app.session.state == FishingSession.State.CHARGING \
			and GameState.owned_baits().size() > 1:
		return "Left/right: bait   B: back to the terminal"
	return "B: back to the terminal" if app.can_leave() else ""

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), TerminalStyle.BACKGROUND)
	if app == null:
		return
	var header := "REEL"
	if app.spot != "":
		header += "  //  %s  //  BAIT: %s" % [String(FishDb.SPOT_NAMES.get(app.spot, app.spot)).to_upper(),
			Bait.info(GameState.current_bait).get("name", GameState.current_bait).to_upper()]
	draw_string(font, Vector2(LEFT, 72), header, HORIZONTAL_ALIGNMENT_LEFT, DESIGN.x - LEFT * 2, TerminalStyle.SIZE_VALUE,
		TerminalStyle.GREEN)
	var y := 150.0
	for line in status_lines():
		draw_string(font, Vector2(LEFT, y), line, HORIZONTAL_ALIGNMENT_LEFT, COLUMN_WIDTH, STATUS_SIZE, TerminalStyle.TEXT)
		y += STATUS_SIZE + 16.0
	if app.screen == ReelApp.Screen.CASTING:
		_draw_instruments(app.session)
	if app.spot != "":
		_draw_feed()
	draw_string(font, Vector2(LEFT, DESIGN.y - 48), hint(), HORIZONTAL_ALIGNMENT_LEFT, DESIGN.x - LEFT * 2,
		TerminalStyle.SIZE_BODY, TerminalStyle.DIM)

func _draw_instruments(session: FishingSession) -> void:
	match session.state:
		FishingSession.State.CHARGING:
			_draw_gauge("POWER", session.power, TerminalStyle.GREEN, GAUGE_TOP)
		FishingSession.State.BITE:
			var flash := TerminalStyle.RED if fmod(time, 0.3) < 0.15 else TerminalStyle.AMBER
			draw_rect(Rect2(LEFT, GAUGE_TOP, COLUMN_WIDTH, GAUGE_HEIGHT * 2), flash, false, 2.0)
		FishingSession.State.REELING:
			_draw_gauge("TENSION", session.tension, tension_colour(session.tension), GAUGE_TOP)
			var red_x := LEFT + COLUMN_WIDTH * RED_ZONE
			draw_line(Vector2(red_x, GAUGE_TOP - 6), Vector2(red_x, GAUGE_TOP + GAUGE_HEIGHT + 6), TerminalStyle.RED, 2.0)
			var line_out := clampf(session.distance / maxf(session.cast_distance + FishingSession.SLACK_ESCAPE, 1.0), 0.0, 1.0)
			_draw_gauge("LINE OUT  %.1f M" % session.distance, line_out, TerminalStyle.DIM, GAUGE_TOP + 90.0)
			if session.is_surging():
				var arrow := "<<< RUNNING LEFT" if session.fish_dir < 0 else "RUNNING RIGHT >>>"
				draw_string(font, Vector2(LEFT, GAUGE_TOP + 190.0), arrow, HORIZONTAL_ALIGNMENT_LEFT, COLUMN_WIDTH,
					TerminalStyle.SIZE_VALUE, TerminalStyle.AMBER)

# A security-camera look: the picture a touch green, scanlines, a caption and a blinking REC
func _draw_feed() -> void:
	var rect := Rect2(FEED_AT, Vector2(FEED_SIZE))
	draw_rect(rect, TerminalStyle.PANEL)
	if feed != null:
		draw_texture_rect(feed, rect, false, Color(0.8, 1.0, 0.85))
	for y in range(int(rect.position.y), int(rect.end.y), 3):
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0, 0, 0, 0.18))
	draw_rect(rect, TerminalStyle.BORDER, false, 1.0)
	draw_string(font, rect.position + Vector2(0, -10), "CAM 01  //  FLOAT", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x,
		TerminalStyle.SIZE_AMBIENT, TerminalStyle.DIM)
	if fmod(time, 1.0) < 0.6:
		draw_circle(rect.position + Vector2(18, 18), 5.0, TerminalStyle.RED)
		draw_string(font, rect.position + Vector2(30, 23), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, TerminalStyle.SIZE_AMBIENT,
			TerminalStyle.RED)

func _draw_gauge(label: String, amount: float, colour: Color, top: float) -> void:
	draw_string(font, Vector2(LEFT, top - 10), label, HORIZONTAL_ALIGNMENT_LEFT, COLUMN_WIDTH, TerminalStyle.SIZE_BODY,
		TerminalStyle.DIM)
	draw_rect(Rect2(LEFT, top, COLUMN_WIDTH, GAUGE_HEIGHT), TerminalStyle.PANEL)
	draw_rect(Rect2(LEFT, top, COLUMN_WIDTH * clampf(amount, 0.0, 1.0), GAUGE_HEIGHT), colour)
	draw_rect(Rect2(LEFT, top, COLUMN_WIDTH, GAUGE_HEIGHT), TerminalStyle.BORDER, false, 1.0)
