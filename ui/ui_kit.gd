class_name UiKit
extends RefCounted
# The look of the interface, after neo-noir film titles and old anime posters: warm bone-white type on near
# black, one hot red for alerts and rewards only, amber and teal for light; anything that warns has a shape or a
# word as well as a colour. Panels are hard-edged with cut corners and
# bracket marks, never rounded. Three faces:
#   DISPLAY  Dela Gothic One: heavy poster type for titles, names and big moments (has kana and kanji)
#   BODY     Rajdhani: narrow and technical, for everything you read
#   MONO     Share Tech Mono: numbers, readouts, machine text

const INK := Color(0.027, 0.027, 0.047)
const PANEL := Color(0.035, 0.035, 0.06, 0.9)
const RED := Color(1.0, 0.17, 0.23)
const AMBER := Color(1.0, 0.7, 0.28)
const TEAL := Color(0.25, 0.91, 1.0)
const GREEN := Color(0.4, 1.0, 0.6)
const PINK := Color(1.0, 0.35, 0.72)
const BONE := Color(0.93, 0.9, 0.84)
const DIM := Color(0.5, 0.52, 0.6)
const FAINT := Color(0.3, 0.31, 0.38)
# Kept for older callers
const TEXT := BONE
const CYAN := TEAL

const DISPLAY_FONT := preload("res://ui/fonts/DelaGothicOne-Regular.ttf")
const BODY_FONT := preload("res://ui/fonts/Rajdhani-Medium.ttf")
const BOLD_FONT := preload("res://ui/fonts/Rajdhani-Bold.ttf")
const MONO_FONT := preload("res://ui/fonts/ShareTechMono-Regular.ttf")

# Who's talking: their colour, their name in kana, and the pitch of their voice blips
const SPEAKERS := {
	"Auntie Rui": {"color": AMBER, "kana": "ルイおばさん", "pitch": 520.0, "mark": "R", "portrait": "rui"},
	"Hex": {"color": GREEN, "kana": "ヘックス", "pitch": 780.0, "mark": "H", "portrait": "hex"},
	"Marta": {"color": PINK, "kana": "マルタ", "pitch": 640.0, "mark": "M", "portrait": "marta"},
	"TIDEWARDEN": {"color": TEAL, "kana": "潮守 // SEAWALL MIND", "pitch": 1400.0, "mark": "◇"},
	"Yuki": {"color": TEAL, "kana": "ユキ", "pitch": 700.0, "mark": "Y", "portrait": "yuki"},
	"Pell": {"color": BONE, "kana": "ペル", "pitch": 560.0, "mark": "P", "portrait": "pell"},
	"Ines": {"color": PINK, "kana": "イネス", "pitch": 660.0, "mark": "I", "portrait": "ines"},
	"Old Bo": {"color": AMBER, "kana": "ボーじい", "pitch": 420.0, "mark": "B", "portrait": "bo"},
	"Sefa": {"color": GREEN, "kana": "セファ", "pitch": 600.0, "mark": "S", "portrait": "sefa"},
	"Local": {"color": DIM, "kana": "通りすがり", "pitch": 600.0, "mark": "?", "portrait": "local_slim"},
}

const WORDS_A_SECOND := 2.5  # 150 a minute, an unhurried reader

static var _theme: Theme
static var text_scale := 1.0  # The player's text size; reading type goes through px()

# Only Dela Gothic One has Japanese. The other three fall back to it, so a place name or a speaker's kana
# drawn in mono or body type shows its characters instead of empty boxes.
static func _static_init() -> void:
	for latin_only_font: FontFile in [BODY_FONT, BOLD_FONT, MONO_FONT]:
		latin_only_font.fallbacks = [DISPLAY_FONT]

# Which of PortraitKit's faces a speaker has, or "" for one drawn as their mark
static func portrait_for(speaker: String) -> String:
	return SPEAKERS.get(speaker, {}).get("portrait", "")

static func seconds_to_read(text: String) -> float:
	return text.split(" ", false).size() / WORDS_A_SECOND

static func px(size: int) -> int:
	return roundi(size * text_scale)

static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font = BODY_FONT
	_theme.default_font_size = 28
	_theme.set_color("font_color", "Label", BONE)
	_theme.set_stylebox("panel", "PanelContainer", panel_style(TEAL))
	_theme.set_stylebox("panel", "Panel", panel_style(TEAL))
	return _theme

static func panel_style(accent: Color, alpha := 0.9, cut := 14.0) -> CutPanelStyle:
	var s := CutPanelStyle.new()
	s.fill = Color(PANEL.r, PANEL.g, PANEL.b, alpha)
	s.accent = accent
	s.cut = cut
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 22
	s.content_margin_bottom = 22
	return s

static func label(text: String, size := 28, color := BONE, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

static func display(text: String, size := 48, color := BONE) -> Label:
	return label(text, size, color, DISPLAY_FONT)

static func mono(text: String, size := 22, color := DIM) -> Label:
	return label(text, size, color, MONO_FONT)

static func bold(text: String, size := 28, color := BONE) -> Label:
	return label(text, size, color, BOLD_FONT)

static func outline(l: Label, size := 8, color := Color(0, 0, 0, 0.85)) -> Label:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)
	return l

# Old-style text hint, kept for places that only want a string
static func hint(buttons: Array) -> String:
	var parts := []
	for pair: Array in buttons:
		parts.append("(%s) %s" % [pair[0], pair[1]])
	return "    ".join(parts)

# A controller face button: a ring with its letter, the way the Deck shows them
static func draw_glyph(ci: CanvasItem, center: Vector2, button: String, radius := 15.0, color := BONE) -> void:
	var font := BOLD_FONT
	if button in ["A", "B", "X", "Y"]:
		ci.draw_circle(center, radius, Color(color.r, color.g, color.b, 0.12))
		ci.draw_arc(center, radius, 0, TAU, 32, color, 2.0, true)
		var size := int(radius * 1.25)
		var w := font.get_string_size(button, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		ci.draw_string(font, center + Vector2(-w / 2.0, size * 0.36), button, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	else:
		# Triggers, sticks and menu: a tag with the name
		draw_keycap(ci, center, button, radius, color)

static func glyph_width(button: String, radius := 15.0) -> float:
	if button in ["A", "B", "X", "Y"]:
		return radius * 2.0
	return keycap_width(button, radius)

# A keyboard key, or a pad control without a face-button ring: a square tag with the name
static func draw_keycap(ci: CanvasItem, center: Vector2, key_name: String, radius := 15.0, color := BONE) -> void:
	var size := int(radius * 1.0)
	var text_width := BOLD_FONT.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center.x - text_width / 2.0 - 8, center.y - radius * 0.8, text_width + 16, radius * 1.6)
	ci.draw_rect(rect, Color(color.r, color.g, color.b, 0.12))
	ci.draw_rect(rect, color, false, 2.0)
	ci.draw_string(BOLD_FONT, Vector2(rect.position.x + 8, center.y + size * 0.36), key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func keycap_width(key_name: String, radius := 15.0) -> float:
	return BOLD_FONT.get_string_size(key_name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(radius)).x + 16

# A fish in profile, drawn from its shape and colour (the same numbers FishKit builds it from in 3D). Data catches draw as a chip.
static func draw_fish(ci: CanvasItem, center: Vector2, length: float, fish: Dictionary, known := true, glow := true) -> void:
	var c: Array = fish.get("color", [0.8, 0.8, 0.8])
	var color := Color(c[0], c[1], c[2]) if known else Color(0.18, 0.19, 0.24)
	if fish.get("kind", "fish") == "data":
		_draw_chip(ci, center, length * 0.42, color, known)
		return
	# The fish's shape (FishKit, data/fish.json): its depth, tail, fins and glow. One without falls back to a
	# shape made from its id.
	var shape: Dictionary = fish.get("shape", {})
	var h := hash(fish.get("id", ""))
	var depth := length * (float(shape.depth) if shape.has("depth") else 0.24 + float(h % 7) * 0.025)  # Body height
	depth = minf(depth, length * 0.6)
	var tail_kind: String = shape.get("tail", "fork")
	var tail := length * (0.34 if tail_kind == "whip" else (0.2 if shape.has("tail") else 0.2 + float((h >> 3) % 5) * 0.02))
	var body_len := length - tail
	var nose := center + Vector2(body_len / 2.0, 0)
	var pts := PackedVector2Array()
	for i in 25:
		var t := float(i) / 24.0 * TAU
		var x := cos(t) * body_len / 2.0
		var bulge := 1.0 + 0.25 * cos(t)  # Fuller toward the head
		pts.append(center + Vector2(x, sin(t) * depth / 2.0 * bulge))
	var tail_root := center - Vector2(body_len / 2.0 - 4, 0)
	var tail_pts: PackedVector2Array
	match tail_kind:
		"round":
			tail_pts = PackedVector2Array([tail_root, tail_root + Vector2(-tail * 0.5, -depth * 0.5),
				tail_root + Vector2(-tail, -depth * 0.3), tail_root + Vector2(-tail, depth * 0.3), tail_root + Vector2(-tail * 0.5, depth * 0.5)])
		"whip":
			tail_pts = PackedVector2Array([tail_root + Vector2(4, -depth * 0.12), tail_root + Vector2(-tail, 0), tail_root + Vector2(4, depth * 0.12)])
		_:
			tail_pts = PackedVector2Array([tail_root, tail_root + Vector2(-tail, -depth * 0.55),
				tail_root + Vector2(-tail * 0.7, 0), tail_root + Vector2(-tail, depth * 0.55)])
	var fins: Array[PackedVector2Array] = []
	match shape.get("fins", "none"):
		"spines":
			for i in 4:
				var x := body_len * (0.12 - i * 0.12)
				fins.append(PackedVector2Array([center + Vector2(x + body_len * 0.04, -depth * 0.4),
					center + Vector2(x - body_len * 0.02, -depth * 0.8), center + Vector2(x - body_len * 0.06, -depth * 0.38)]))
		"sails":
			fins.append(PackedVector2Array([center + Vector2(body_len * 0.18, -depth * 0.42), center + Vector2(body_len * 0.02, -depth * 1.25),
				center + Vector2(-body_len * 0.22, -depth * 1.0), center + Vector2(-body_len * 0.3, -depth * 0.3)]))
		_:
			fins.append(PackedVector2Array([center + Vector2(-body_len * 0.05, -depth * 0.42),
				center + Vector2(-body_len * 0.22, -depth * 0.85), center + Vector2(-body_len * 0.28, -depth * 0.38)]))
	if glow and known:
		for i in 3:
			var g := Color(color.r, color.g, color.b, 0.06)
			var grown := PackedVector2Array()
			for p in pts:
				grown.append(center + (p - center) * (1.12 + i * 0.1))
			ci.draw_colored_polygon(grown, g)
	ci.draw_colored_polygon(tail_pts, color.darkened(0.25))
	for fin in fins:
		ci.draw_colored_polygon(fin, color.darkened(0.15))
	ci.draw_colored_polygon(pts, color)
	if known:
		# Belly shade, gill line and eye
		var belly := PackedVector2Array()
		for i in 13:
			var t := float(i) / 12.0 * PI
			belly.append(center + Vector2(cos(t) * body_len / 2.0 * 0.9, sin(t) * depth / 2.0 * 0.9))
		ci.draw_colored_polygon(belly, color.darkened(0.3))
		ci.draw_arc(nose - Vector2(body_len * 0.24, 0), depth * 0.38, -0.9, 0.9, 10, INK, 2.0)
		ci.draw_circle(nose - Vector2(body_len * 0.12, depth * 0.08), maxf(2.0, depth * 0.07), INK)
		match shape.get("glow", "none"):
			"stripe":
				ci.draw_line(center + Vector2(body_len * 0.3, -depth * 0.02), center - Vector2(body_len * 0.35, depth * 0.02),
					color.lightened(0.5), maxf(2.0, depth * 0.07))
			"lure":
				var stalk_top := nose + Vector2(body_len * 0.02, -depth * 0.95)
				ci.draw_polyline(PackedVector2Array([nose - Vector2(body_len * 0.2, depth * 0.4), nose - Vector2(body_len * 0.05, depth * 0.85), stalk_top]),
					color.darkened(0.4), 2.0, true)
				ci.draw_circle(stalk_top, maxf(3.0, depth * 0.1), color.lightened(0.6))
	else:
		var font := DISPLAY_FONT
		ci.draw_string(font, center + Vector2(-length * 0.08, depth * 0.2), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(depth * 0.7), FAINT.lightened(0.2))

# A five-pointed star, filled or as an outline
static func draw_star(ci: Object, center: Vector2, radius: float, color: Color, filled := true) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		points.append(center + Vector2(cos(a), sin(a)) * (radius if i % 2 == 0 else radius * 0.45))
	if filled:
		ci.draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		ci.draw_polyline(points, color, 2.0, true)

# A heart from two lobes and a point; hollow ones are an outline, so an empty one reads as empty, not failed
static func draw_heart(ci: Object, center: Vector2, radius: float, color: Color, filled := true) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		points.append(center + Vector2(x, y) * radius / 16.0)
	if filled:
		ci.draw_colored_polygon(points, color)
	else:
		points.append(points[0])
		ci.draw_polyline(points, color, 2.0, true)

# A row of hearts or stars ending at right_x: filled of total. Returns its width.
static func draw_meter(ci: Object, right_x: float, center_y: float, kind: String, filled: int, total: int, radius: float, color: Color) -> float:
	var step := radius * (2.7 if kind == "heart" else 2.4)
	var width := step * total
	for i in total:
		var c := Vector2(right_x - width + step * (i + 0.5), center_y)
		var on := i < filled
		if kind == "heart":
			draw_heart(ci, c, radius, color if on else DIM, on)
		else:
			draw_star(ci, c, radius, color if on else DIM, on)
	return width

static func _draw_chip(ci: CanvasItem, center: Vector2, r: float, color: Color, known: bool) -> void:
	var rect := Rect2(center - Vector2(r, r * 0.7), Vector2(r * 2, r * 1.4))
	for i in 6:
		var x := rect.position.x + r * 0.3 + i * r * 0.28
		ci.draw_line(Vector2(x, rect.position.y - r * 0.2), Vector2(x, rect.end.y + r * 0.2), color.darkened(0.3), 3.0)
	ci.draw_rect(rect, INK)
	ci.draw_rect(rect, color, false, 3.0)
	if known:
		ci.draw_rect(rect.grow(-r * 0.3), Color(color.r, color.g, color.b, 0.25))
		ci.draw_string(MONO_FONT, rect.position + Vector2(r * 0.32, r * 0.9), "0x7F", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.42), color)
