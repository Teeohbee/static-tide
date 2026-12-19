class_name FishingHud
extends Control
# The instruments while fishing from the bow, drawn beside the float in the ward's own look (not the terminal's):
# a power arc on the water where the cast will land while charging, with the bait on the hook as a chip; a bracket on the float while it
# sits, flashing when it bites; and while reeling, the line's tension as an arc beside the float (the stretch past
# the red line hatched, pulsing when you're in it), chevrons the way the fish runs, and the line out in MONO.
# FishMode sets where things are on screen each frame (float_at, aim_at, run_dir); this draws only. The prompts
# stay on the HUD's PromptBar.

const RED_LINE := 0.8  # Tension past this is close to snapping
const ARC_RADIUS := 70.0
const ARC_WIDTH := 11.0
const ARC_FROM := -PI * 0.42  # The tension arc sweeps up the float's right-hand side, bottom to top
const ARC_TO := PI * 0.42
const POWER_RADIUS := 44.0
const LABEL_SIZE := 20  # Never under 18 px at 800p
const NUMBER_SIZE := 22

# What to draw, set by FishMode each frame
var session: FishingSession
var float_at := Vector2.ZERO  # The float on screen
var float_on_screen := false
var aim_at := Vector2.ZERO  # Where a cast at this power would land, on screen
var run_dir := Vector2.RIGHT  # Which way on screen the fish runs when fish_dir is +1
var bait := Bait.DEFAULT
var bait_left := 0  # How many of the bait are left; -1 for one that never runs out
var fish_name := ""  # What's on the line, if the sonar can tell
var time := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	queue_redraw()

static func tension_colour(tension: float) -> Color:
	if tension >= RED_LINE:
		return UiKit.RED
	if tension >= 0.55:
		return UiKit.AMBER
	return UiKit.TEAL

# The chip's words for the bait on the hook
static func bait_text(bait_id: String, left: int) -> String:
	var short: String = Bait.info(bait_id).short
	if left < 0:
		return short
	return "%s  x%d" % [short, left]

func _draw() -> void:
	if session == null:
		return
	match session.state:
		FishingSession.State.CHARGING:
			_draw_power()
		FishingSession.State.WAITING:
			if float_on_screen:
				var nibbling := session.state_detail == "nibble"
				_draw_bracket(float_at, UiKit.AMBER if nibbling else UiKit.BONE, 0.9 if nibbling else 0.55, 1.1 if nibbling else 1.0)
		FishingSession.State.BITE:
			if float_on_screen:
				var flash := UiKit.RED if fmod(time, 0.24) < 0.12 else UiKit.AMBER
				_draw_bracket(float_at, flash, 1.0, 1.25)
		FishingSession.State.REELING:
			if float_on_screen:
				_draw_tension()
				_draw_run()

func _draw_power() -> void:
	var centre := aim_at
	draw_arc(centre, POWER_RADIUS, PI * 0.75, PI * 2.25, 40, Color(UiKit.INK, 0.7), ARC_WIDTH + 4.0, true)
	draw_arc(centre, POWER_RADIUS, PI * 0.75, PI * 2.25, 40, Color(UiKit.FAINT, 0.8), ARC_WIDTH, true)
	if session.power > 0.0:
		draw_arc(centre, POWER_RADIUS, PI * 0.75, lerpf(PI * 0.75, PI * 2.25, session.power), 40, UiKit.AMBER, ARC_WIDTH, true)
	_draw_bait_chip(centre + Vector2(POWER_RADIUS + 22.0, -16.0))

# The bait as an icon and its name, in a cut-corner chip
func _draw_bait_chip(at: Vector2) -> void:
	var text := bait_text(bait, bait_left)
	var width := UiKit.MONO_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x + 52.0
	var rect := Rect2(at, Vector2(width, 34))
	UiKit.panel_style(UiKit.AMBER, 0.85, 8.0).draw(get_canvas_item(), rect)
	draw_bait_icon(self, rect.position + Vector2(20, 17), bait, 9.0)
	draw_string(UiKit.MONO_FONT, rect.position + Vector2(38, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, UiKit.BONE)

# Each bait's mark: a worm's squiggle, a shrimp's curl, a cluster of roe, the lure's spark
static func draw_bait_icon(ci: CanvasItem, centre: Vector2, bait_id: String, r: float) -> void:
	match bait_id:
		"shrimp":
			ci.draw_arc(centre, r, -PI * 0.2, PI * 1.3, 12, UiKit.PINK, 3.0, true)
			ci.draw_circle(centre + Vector2(r, -r * 0.5), 2.5, UiKit.PINK)
		"roe":
			for offset: Vector2 in [Vector2(-0.45, 0.3), Vector2(0.45, 0.3), Vector2(0, -0.45)]:
				ci.draw_circle(centre + offset * r, r * 0.42, Color(0.9, 0.92, 1.0))
		"spark":
			var bolt := PackedVector2Array([centre + Vector2(0.2, -1.1) * r, centre + Vector2(-0.5, 0.1) * r,
				centre + Vector2(0.05, 0.1) * r, centre + Vector2(-0.2, 1.1) * r, centre + Vector2(0.55, -0.15) * r,
				centre + Vector2(0.0, -0.15) * r])
			ci.draw_colored_polygon(bolt, UiKit.TEAL)
		_:
			var points := PackedVector2Array()
			for i in 9:
				var t := float(i) / 8.0
				points.append(centre + Vector2(lerpf(-r, r, t), sin(t * TAU * 1.5) * r * 0.4))
			ci.draw_polyline(points, Color(0.85, 0.45, 0.5), 3.0, true)

# Four corner marks round the float
func _draw_bracket(at: Vector2, colour: Color, alpha: float, grow := 1.0) -> void:
	var half := 22.0 * grow
	var arm := 9.0 * grow
	var c := Color(colour, alpha)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = at + corner * half
		draw_line(p, p - Vector2(corner.x * arm, 0), c, 2.0)
		draw_line(p, p - Vector2(0, corner.y * arm), c, 2.0)

func _draw_tension() -> void:
	var centre := float_at
	var tension := clampf(session.tension, 0.0, 1.0)
	var red_at := lerpf(ARC_FROM, ARC_TO, RED_LINE)
	# The track, then the red line's stretch hatched, then the fill
	draw_arc(centre, ARC_RADIUS, -ARC_TO, -ARC_FROM, 32, Color(UiKit.INK, 0.7), ARC_WIDTH + 4.0, true)
	draw_arc(centre, ARC_RADIUS, -red_at, -ARC_FROM, 32, Color(UiKit.FAINT, 0.85), ARC_WIDTH, true)
	var in_the_red := tension >= RED_LINE
	var pulse := 0.5 + 0.5 * sin(time * 18.0) if in_the_red else 0.0
	draw_arc(centre, ARC_RADIUS, -ARC_TO, -red_at, 12, Color(UiKit.RED, 0.25 + 0.35 * pulse), ARC_WIDTH, true)
	for i in 7:
		var angle := lerpf(red_at, ARC_TO, (i + 0.5) / 7.0)
		var inner := centre + Vector2(cos(-angle), sin(-angle)) * (ARC_RADIUS - ARC_WIDTH * 0.5)
		var outer := centre + Vector2(cos(-angle - 0.06), sin(-angle - 0.06)) * (ARC_RADIUS + ARC_WIDTH * 0.5)
		draw_line(inner, outer, Color(UiKit.RED, 0.9), 2.0)
	if tension > 0.0:
		var to := lerpf(ARC_FROM, ARC_TO, tension)
		draw_arc(centre, ARC_RADIUS, -to, -ARC_FROM, 32, tension_colour(tension), ARC_WIDTH - 2.0, true)
	var red_mark := centre + Vector2(cos(-red_at), sin(-red_at)) * ARC_RADIUS
	draw_line(red_mark - Vector2(cos(-red_at), sin(-red_at)) * 10.0, red_mark + Vector2(cos(-red_at), sin(-red_at)) * 10.0, UiKit.RED, 3.0)
	# Line out, and what's on it if the sonar can tell, under the arc
	var readout := "LINE %4.1f M" % session.distance
	var at := centre + Vector2(ARC_RADIUS * 0.4, ARC_RADIUS + 30.0)
	draw_string(UiKit.MONO_FONT, at + Vector2(1, 1), readout, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, Color(UiKit.INK, 0.8))
	draw_string(UiKit.MONO_FONT, at, readout, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_SIZE, UiKit.BONE)
	if fish_name != "":
		draw_string(UiKit.BOLD_FONT, at + Vector2(0, 26), fish_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, UiKit.TEAL)

# Chevrons beside the float, pointing the way it runs. Before a run they flicker, faint: the tell.
func _draw_run() -> void:
	if session.is_telling():
		_draw_tell()
		return
	if not session.is_surging():
		return
	var direction := run_dir.normalized() * float(session.fish_dir)
	var across := Vector2(-direction.y, direction.x)
	for i in 3:
		var phase := fmod(time * 3.0 + i / 3.0, 1.0)
		var tip := float_at + direction * (40.0 + 26.0 * i + 10.0 * phase)
		var colour := Color(UiKit.AMBER, 1.0 - phase * 0.6)
		draw_polyline(PackedVector2Array([tip - direction * 12.0 + across * 12.0, tip, tip - direction * 12.0 - across * 12.0]),
			colour, 4.0, true)

func _draw_tell() -> void:
	if fmod(time, 0.16) > 0.08:
		return
	var direction := run_dir.normalized() * float(session.fish_dir)
	var across := Vector2(-direction.y, direction.x)
	var tip := float_at + direction * 44.0
	draw_polyline(PackedVector2Array([tip - direction * 12.0 + across * 12.0, tip, tip - direction * 12.0 - across * 12.0]),
		Color(UiKit.AMBER, 0.55), 3.0, true)
