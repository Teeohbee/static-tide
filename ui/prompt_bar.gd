class_name PromptBar
extends Control
# A row of controller prompts: button glyph, then what it does. Centred on its own position.

var prompts: Array = []  # [[button, text], ...]
var font_size := 24
var color := UiKit.BONE
var align := HORIZONTAL_ALIGNMENT_CENTER

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 40)

func set_prompts(p: Array) -> void:
	if p == prompts:
		return
	prompts = p
	queue_redraw()

func _total_width() -> float:
	var w := 0.0
	for pair in prompts:
		w += UiKit.glyph_width(pair[0]) + 10 + UiKit.BOLD_FONT.get_string_size(String(pair[1]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 34
	return w - 34

func _draw() -> void:
	if prompts.is_empty():
		return
	var x := 0.0
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = (size.x - _total_width()) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - _total_width()
	var cy := size.y / 2.0
	for pair in prompts:
		var gw := UiKit.glyph_width(pair[0])
		# A soft dark backing so prompts read over bright neon
		var text := String(pair[1]).to_upper()
		var tw := UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_rect(Rect2(x - 8, cy - 20, gw + tw + 26, 40), Color(0, 0, 0, 0.45))
		UiKit.draw_glyph(self, Vector2(x + gw / 2.0, cy), pair[0], 15.0, color)
		x += gw + 10
		draw_string(UiKit.BOLD_FONT, Vector2(x, cy + font_size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		x += tw + 34
