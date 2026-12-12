class_name FishingOverlay
extends Control
# The cast, drawn as instruments: a segmented power gauge while charging, a calm readout while the float sits,
# a red BITE! that shakes the screen, and while reeling, a tall segmented tension gauge with its red zone, the
# line as a tape measure with the fish on it, and chevrons for which way the fish is running.

const SEGMENTS := 24

var session: FishingSession
var sonar := 0  # The barge's sonar: 1 or more names what's on the line while you reel
var prompts: PromptBar
var _time := 0.0
var _state_time := 0.0
var _last_state := -1

# Kept for tests and older code
var status_label: Label
var hint_label: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	prompts = PromptBar.new()
	prompts.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompts.offset_top = -78
	prompts.offset_bottom = -34
	add_child(prompts)
	status_label = Label.new()
	status_label.visible = false
	add_child(status_label)
	hint_label = Label.new()
	hint_label.visible = false
	add_child(hint_label)
	visible = false

func _process(delta: float) -> void:
	if not visible or session == null:
		return
	_time += delta
	if session.state != _last_state:
		_last_state = session.state
		_state_time = 0.0
	_state_time += delta
	match session.state:
		FishingSession.State.CHARGING:
			var p := [["A", "Hold to charge, let go to cast"]]
			if GameState.owned_baits().size() > 1:
				p.append(["◀ ▶", "Bait"])
			p.append(["B", "Stop fishing"])
			prompts.set_prompts(p)
		FishingSession.State.WAITING:
			prompts.set_prompts([["A", "Too soon pulls it in"]])
		FishingSession.State.BITE:
			prompts.set_prompts([["A", "Hook it!"]])
		FishingSession.State.REELING:
			prompts.set_prompts([["RT", "Reel"], ["STICK", "Against its run"]])
		_:
			prompts.set_prompts([])
	status_label.text = _status_text()
	queue_redraw()

func _status_text() -> String:
	match session.state:
		FishingSession.State.BITE:
			return "BITE!"
		FishingSession.State.REELING:
			return "%.1f m" % session.distance
		FishingSession.State.WAITING:
			return "..."
	return ""

func _draw() -> void:
	if session == null:
		return
	var s := size
	var center := s / 2.0
	match session.state:
		FishingSession.State.CHARGING:
			_draw_power(Vector2(center.x, s.y - 150))
		FishingSession.State.WAITING:
			var dots := ".".repeat(1 + int(_time * 2.0) % 3)
			_center_text("WAITING" + dots, s.y * 0.2, 30, UiKit.DIM, UiKit.BOLD_FONT)
			_center_text("WATCH THE FLOAT", s.y * 0.2 + 32, 18, UiKit.FAINT, UiKit.MONO_FONT)
		FishingSession.State.BITE:
			var shake := Vector2(sin(_time * 70.0), cos(_time * 63.0)) * 6.0
			var pop := lerpf(1.6, 1.0, ease(clampf(_state_time / 0.12, 0, 1), 0.3))
			draw_set_transform(Vector2(center.x, s.y * 0.26) + shake, -0.05, Vector2.ONE * pop)
			var w := UiKit.DISPLAY_FONT.get_string_size("BITE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 110).x
			draw_string(UiKit.DISPLAY_FONT, Vector2(-w / 2 + 5, 40), "BITE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 110, Color(UiKit.TEAL, 0.5))
			draw_string(UiKit.DISPLAY_FONT, Vector2(-w / 2, 40), "BITE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 110, UiKit.RED)
			draw_set_transform(Vector2.ZERO)
			# Red flashes at the screen edge
			var a := 0.25 * absf(sin(_time * 18.0))
			draw_rect(Rect2(0, 0, s.x, 10), Color(UiKit.RED, a * 3))
			draw_rect(Rect2(0, s.y - 10, s.x, 10), Color(UiKit.RED, a * 3))
		FishingSession.State.REELING:
			_draw_reeling()

static func sonar_class(fish: Dictionary) -> String:
	if fish.get("kind") == "data":
		return "DATA"
	if fish.get("heavy", false):
		return "HEAVY"
	return "LIGHT" if float(fish.get("strength", 0.0)) < 0.35 else "MEDIUM"

func _center_text(text: String, y: float, size: int, color: Color, font: Font) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2((self.size.x - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_power(at: Vector2) -> void:
	var width := 520.0
	var seg_w := width / SEGMENTS
	var left := at.x - width / 2.0
	draw_string(UiKit.MONO_FONT, Vector2(left, at.y - 18), "CAST POWER", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	var pct := "%3d%%" % int(session.power * 100)
	draw_string(UiKit.MONO_FONT, Vector2(at.x + width / 2.0 - 54, at.y - 18), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.BONE)
	for i in SEGMENTS:
		var t := float(i) / SEGMENTS
		var r := Rect2(left + i * seg_w, at.y, seg_w - 4, 30)
		var on := t < session.power
		var col := UiKit.TEAL.lerp(UiKit.RED, t)
		draw_rect(r, col if on else Color(col, 0.12))
	if session.power == 0.0:
		_center_text("CAST", at.y - 60, 44, UiKit.BONE, UiKit.DISPLAY_FONT)
	# The bait on the hook, and how many are left
	var id := GameState.current_bait
	var info := Bait.info(id)
	var count := "" if id == Bait.DEFAULT or info.lure else "  x%d" % GameState.bait.get(id, 0)
	var text: String = "BAIT  //  %s%s" % [info.name.to_upper(), count]
	var tw := UiKit.MONO_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var box := Rect2(at.x - tw / 2.0 - 14, at.y + 38, tw + 28, 26)
	draw_rect(box, Color(0.02, 0.02, 0.04, 0.85))
	draw_rect(Rect2(box.position, Vector2(4, box.size.y)), UiKit.AMBER if id != Bait.DEFAULT else UiKit.FAINT)
	draw_string(UiKit.MONO_FONT, box.position + Vector2(14, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.BONE)

func _draw_reeling() -> void:
	var s := size
	var t := session.tension
	# --- Tension gauge, right side ---
	var gauge := Rect2(s.x - 110, s.y * 0.5 - 220, 40, 440)
	var seg_h := gauge.size.y / SEGMENTS
	var danger := t > 0.75
	var flash := danger and fmod(_time, 0.2) < 0.1
	for i in SEGMENTS:
		var level := float(i + 1) / SEGMENTS
		var r := Rect2(gauge.position.x, gauge.end.y - (i + 1) * seg_h, gauge.size.x, seg_h - 3)
		var col := UiKit.GREEN
		if level > 0.75:
			col = UiKit.RED
		elif level > 0.5:
			col = UiKit.AMBER
		var on := level <= t + 0.001
		draw_rect(r, col if on else Color(col, 0.1))
	draw_rect(gauge.grow(6), UiKit.RED if flash else UiKit.FAINT, false, 2.0)
	draw_line(Vector2(gauge.position.x - 16, gauge.end.y - gauge.size.y * 0.75), Vector2(gauge.end.x + 16, gauge.end.y - gauge.size.y * 0.75), UiKit.RED, 2.0)
	draw_string(UiKit.MONO_FONT, Vector2(gauge.position.x - 14, gauge.end.y + 34), "TENSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.RED if danger else UiKit.DIM)
	draw_string(UiKit.MONO_FONT, Vector2(gauge.position.x - 4, gauge.position.y - 18), "%3d" % int(t * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.RED if danger else UiKit.BONE)
	if danger:
		_center_text("EASE OFF", s.y * 0.2, 34, Color(UiKit.RED, 0.6 + 0.4 * absf(sin(_time * 10.0))), UiKit.DISPLAY_FONT)
	# --- The line as a tape: you at the left, the fish on it, the escape mark at the right ---
	var tape := Rect2(s.x * 0.5 - 340, s.y - 150, 680, 4)
	var max_d := session.cast_distance + FishingSession.SLACK_ESCAPE
	draw_rect(tape, UiKit.FAINT)
	for i in 21:
		var x := tape.position.x + tape.size.x * i / 20.0
		draw_line(Vector2(x, tape.position.y), Vector2(x, tape.position.y - (12 if i % 5 == 0 else 6)), UiKit.FAINT, 1.0)
	var escape_x := tape.position.x + tape.size.x * clampf(session.cast_distance / max_d, 0, 1)
	draw_rect(Rect2(escape_x, tape.position.y - 3, tape.end.x - escape_x, 10), Color(UiKit.RED, 0.35))
	draw_string(UiKit.MONO_FONT, Vector2(tape.end.x - 70, tape.position.y + 30), "SLACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.RED)
	draw_string(UiKit.MONO_FONT, Vector2(tape.position.x, tape.position.y + 30), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.TEAL)
	var fx := tape.position.x + tape.size.x * clampf(session.distance / max_d, 0, 1)
	draw_rect(Rect2(tape.position.x, tape.position.y, fx - tape.position.x, 4), UiKit.TEAL)
	var fish_draw := {"id": session.fish.get("id", ""), "color": [0.95, 0.95, 1.0], "kind": session.fish.get("kind", "fish")}
	if sonar > 0:
		fish_draw.color = session.fish.get("color", fish_draw.color)
		var read := "SONAR  //  %s  //  %s" % [String(session.fish.get("name", "?")).to_upper(), sonar_class(session.fish)]
		draw_string(UiKit.MONO_FONT, Vector2(tape.position.x, tape.position.y - 96), read, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.TEAL)
	UiKit.draw_fish(self, Vector2(fx, tape.position.y - 22), 54, fish_draw, true, false)
	var dist := "%.1f M" % session.distance
	var dw := UiKit.MONO_FONT.get_string_size(dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(UiKit.MONO_FONT, Vector2(s.x * 0.5 - dw / 2.0, tape.position.y - 60), dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiKit.BONE)
	# --- The run: chevrons sweeping toward the side the fish is pulling ---
	if session.fish_dir != 0:
		var side := float(session.fish_dir)
		var cy := s.y * 0.5
		for i in 4:
			var x := s.x * 0.5 + side * (180 + i * 34)
			var pulse := 0.25 + 0.75 * clampf(sin(_time * 12.0 - i * 0.9) * 0.5 + 0.5, 0, 1)
			var col := Color(UiKit.PINK, pulse)
			draw_polyline(PackedVector2Array([Vector2(x, cy - 30), Vector2(x + side * 24, cy), Vector2(x, cy + 30)]), col, 7.0)
		var hint := "STEER %s" % ("LEFT" if side > 0 else "RIGHT")
		var hw := UiKit.BOLD_FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var hx := s.x * 0.5 - side * 200 - hw / 2.0
		draw_string(UiKit.BOLD_FONT, Vector2(hx, cy + 10), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(UiKit.BONE, 0.8))
