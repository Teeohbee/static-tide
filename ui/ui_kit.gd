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
