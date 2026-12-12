class_name FishingOverlay
extends Control
# Draws the cast: a power meter while charging, a calm float while waiting, a flash on the bite, and while
# reeling, the tension bar, the line out and which way the fish is running.

var session: FishingSession
var status_label: Label
var hint_label: Label
var _flash := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	status_label = UiKit.label("", 40, UiKit.TEXT)
	status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.position.y = 120
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	status_label.add_theme_constant_override("outline_size", 10)
	add_child(status_label)
	hint_label = UiKit.label("", 22, UiKit.DIM)
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label.position.y = -60
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint_label.add_theme_constant_override("outline_size", 8)
	add_child(hint_label)
	visible = false

func _process(delta: float) -> void:
	if not visible or session == null:
		return
	_flash += delta
	match session.state:
		FishingSession.State.CHARGING:
			status_label.text = "Cast" if session.power == 0.0 else ""
			hint_label.text = UiKit.hint([["Hold A", "charge, let go to cast"], ["B", "stop fishing"]])
		FishingSession.State.WAITING:
			status_label.text = "..."
			hint_label.text = "Wait for the float to dip"
		FishingSession.State.BITE:
			status_label.text = "BITE!"
			status_label.add_theme_color_override("font_color", UiKit.PINK if fmod(_flash, 0.2) < 0.1 else UiKit.AMBER)
			hint_label.text = UiKit.hint([["A", "hook it!"]])
		FishingSession.State.REELING:
			status_label.add_theme_color_override("font_color", UiKit.TEXT)
			status_label.text = "%.1f m" % session.distance
			hint_label.text = UiKit.hint([["Hold RT or A", "reel"], ["Stick", "steer against its run"]])
		_:
			status_label.text = ""
			hint_label.text = ""
	queue_redraw()

func _draw() -> void:
	if session == null:
		return
	var center := Vector2(size.x / 2, size.y / 2)
	if session.state == FishingSession.State.CHARGING:
		var bar := Rect2(center.x - 220, size.y - 170, 440, 26)
		draw_rect(bar, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * session.power, bar.size.y)), UiKit.CYAN.lerp(UiKit.PINK, session.power))
		draw_rect(bar, UiKit.CYAN, false, 2)
	elif session.state == FishingSession.State.REELING:
		# Tension: a tall bar at the right that glows red near the top
		var bar := Rect2(size.x - 120, center.y - 200, 34, 400)
		draw_rect(bar, Color(0, 0, 0, 0.6))
		var t := session.tension
		var fill_color := UiKit.GREEN.lerp(UiKit.AMBER, clampf(t * 1.6, 0, 1)).lerp(Color(1, 0.15, 0.2), clampf((t - 0.6) * 2.5, 0, 1))
		var h := bar.size.y * t
		draw_rect(Rect2(bar.position.x, bar.end.y - h, bar.size.x, h), fill_color)
		draw_rect(bar, Color(1, 1, 1, 0.6), false, 2)
		draw_line(Vector2(bar.position.x - 6, bar.position.y + bar.size.y * 0.25), Vector2(bar.end.x + 6, bar.position.y + bar.size.y * 0.25), Color(1, 0.3, 0.3, 0.8), 2)
		draw_string(get_theme_default_font(), Vector2(bar.position.x - 30, bar.end.y + 34), "TENSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
		# Line out: how close the fish is
		var track := Rect2(center.x - 300, size.y - 170, 600, 10)
		draw_rect(track, Color(0, 0, 0, 0.6))
		var max_d := session.cast_distance + FishingSession.SLACK_ESCAPE
		var fx := track.position.x + track.size.x * clampf(session.distance / max_d, 0, 1)
		draw_circle(Vector2(fx, track.get_center().y), 12, UiKit.PINK)
		draw_circle(Vector2(track.position.x, track.get_center().y), 8, UiKit.CYAN)
		# The fish's run: arrows on the side it's pulling toward
		if session.fish_dir != 0:
			var side := float(session.fish_dir)
			var ax := center.x + side * 260
			for i in 3:
				var x := ax + side * i * 26
				var pulse := 0.5 + 0.5 * sin(_flash * 12 - i)
				var col := Color(1, 0.4, 0.6, pulse)
				draw_colored_polygon(PackedVector2Array([Vector2(x, center.y - 22), Vector2(x + side * 22, center.y), Vector2(x, center.y + 22)]), col)
