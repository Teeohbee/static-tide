class_name PromptBar
extends Control
# A row of controller prompts: button glyph, then what it does. Centred on its own position.
# Callers name buttons by their pad label ("A", "RT", "D-PAD"); the bar draws them for the device in hand, using
# InputGlyphs: a Steam Deck icon on a pad (or the drawn label where there's no icon), the keycap on a keyboard.

const GLYPH_RADIUS := 15.0
# The Steam Deck SVGs draw their button ring across 48 of their 64 pixels, so a 40 px icon has a 30 px ring:
# the same size as the drawn face buttons. The SVGs import at that size (svg/scale 0.625).
const PAD_ICON_DRAWN_SIZE := 40.0

var prompts: Array = []  # [[button, text], ...]
var font_size := 24
var color := UiKit.BONE
var align := HORIZONTAL_ALIGNMENT_CENTER

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 40)

# Connected each time the bar enters the tree, because it disconnects each time it leaves
func _enter_tree() -> void:
	if not InputGlyphs.device_changed.is_connected(_on_device_changed):
		InputGlyphs.device_changed.connect(_on_device_changed)

func _exit_tree() -> void:
	if InputGlyphs.device_changed.is_connected(_on_device_changed):
		InputGlyphs.device_changed.disconnect(_on_device_changed)

func _on_device_changed(_new_mode: int) -> void:
	queue_redraw()

func set_prompts(p: Array) -> void:
	if p == prompts:
		return
	prompts = p
	queue_redraw()

# How a button label draws right now: {"kind": "pad_icon", "icon": Texture2D}, {"kind": "pad_label", "text": ...}
# or {"kind": "keycap", "text": ...}. A label the input map doesn't know draws as written.
static func glyph_for_button(button: String) -> Dictionary:
	if InputGlyphs.mode == InputGlyphs.Mode.PAD:
		var pad_icon := InputGlyphs.pad_icon(button)
		if pad_icon:
			return {"kind": "pad_icon", "icon": pad_icon}
		return {"kind": "pad_label", "text": InputGlyphs.pad_label(button)}
	var keycap := InputGlyphs.keycap(button)
	if keycap.is_empty():
		keycap = button
	return {"kind": "keycap", "text": keycap}

func glyph_width(glyph: Dictionary) -> float:
	match glyph.kind:
		"pad_icon":
			return GLYPH_RADIUS * 2.0
		"pad_label":
			return UiKit.glyph_width(glyph.text, GLYPH_RADIUS)
		_:
			return UiKit.keycap_width(glyph.text, GLYPH_RADIUS)

func draw_button_glyph(glyph: Dictionary, center: Vector2) -> void:
	match glyph.kind:
		"pad_icon":
			# The icons are white on clear, so modulating by the bar's colour tints them to match the type
			var icon_rect := Rect2(center - Vector2.ONE * PAD_ICON_DRAWN_SIZE / 2.0, Vector2.ONE * PAD_ICON_DRAWN_SIZE)
			draw_texture_rect(glyph.icon, icon_rect, false, color)
		"pad_label":
			UiKit.draw_glyph(self, center, glyph.text, GLYPH_RADIUS, color)
		_:
			UiKit.draw_keycap(self, center, glyph.text, GLYPH_RADIUS, color)

func total_width() -> float:
	var width := 0.0
	for pair: Array in prompts:
		width += glyph_width(glyph_for_button(pair[0])) + 10 + UiKit.BOLD_FONT.get_string_size(String(pair[1]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 34
	return width - 34

func _draw() -> void:
	if prompts.is_empty():
		return
	var x := 0.0
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = (size.x - total_width()) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - total_width()
	var cy := size.y / 2.0
	for pair: Array in prompts:
		var glyph := glyph_for_button(pair[0])
		var gw := glyph_width(glyph)
		# A soft dark backing so prompts read over bright neon
		var text := String(pair[1]).to_upper()
		var tw := UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_rect(Rect2(x - 8, cy - 20, gw + tw + 26, 40), Color(0, 0, 0, 0.45))
		draw_button_glyph(glyph, Vector2(x + gw / 2.0, cy))
		x += gw + 10
		draw_string(UiKit.BOLD_FONT, Vector2(x, cy + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		x += tw + 34
