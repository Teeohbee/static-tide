class_name UiKit
extends RefCounted
# The look of every panel: dark glass with a thin neon edge, and big type that reads from a sofa.

const CYAN := Color(0.3, 0.95, 1.0)
const PINK := Color(1.0, 0.35, 0.75)
const AMBER := Color(1.0, 0.7, 0.3)
const GREEN := Color(0.35, 1.0, 0.55)
const TEXT := Color(0.92, 0.94, 1.0)
const DIM := Color(0.6, 0.65, 0.78)

const SPEAKER_COLORS := {
	"Auntie Rui": AMBER,
	"Hex": GREEN,
	"TIDEWARDEN": CYAN,
}

static var _theme: Theme

static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 26
	_theme.set_color("font_color", "Label", TEXT)
	_theme.set_color("default_color", "RichTextLabel", TEXT)
	_theme.set_stylebox("panel", "PanelContainer", panel_style(CYAN))
	_theme.set_stylebox("panel", "Panel", panel_style(CYAN))
	return _theme

static func panel_style(edge: Color, alpha := 0.82) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.03, 0.07, alpha)
	s.border_color = Color(edge.r, edge.g, edge.b, 0.8)
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 16
	s.content_margin_bottom = 16
	s.shadow_color = Color(edge.r, edge.g, edge.b, 0.18)
	s.shadow_size = 10
	return s

static func label(text: String, size := 26, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

# A controller button hint, like (A) Fish
static func hint(buttons: Array) -> String:
	var parts := []
	for pair in buttons:
		parts.append("(%s) %s" % [pair[0], pair[1]])
	return "    ".join(parts)
