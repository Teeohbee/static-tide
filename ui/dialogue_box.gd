class_name DialogueBox
extends PanelContainer
# Shows lines one at a time, typing them out. Act finishes the typing, then moves on.

signal finished

const CHARS_PER_SECOND := 55.0

var lines: Array = []
var index := 0
var speaker_label: Label
var text_label: Label
var hint_label: Label
var _shown := 0.0

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	custom_minimum_size = Vector2(980, 190)
	offset_left = -490
	offset_right = 490
	offset_top = -240
	offset_bottom = -40
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	add_child(box)
	speaker_label = UiKit.label("", 26, UiKit.AMBER)
	text_label = UiKit.label("", 28)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(930, 90)
	hint_label = UiKit.label("(A) Next", 18, UiKit.DIM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(speaker_label)
	box.add_child(text_label)
	box.add_child(hint_label)
	visible = false

func play(p_lines: Array) -> void:
	lines = p_lines
	index = 0
	visible = true
	_show_line()

func _show_line() -> void:
	var line: Dictionary = lines[index]
	speaker_label.text = line.who
	var color: Color = UiKit.SPEAKER_COLORS.get(line.who, UiKit.TEXT)
	speaker_label.add_theme_color_override("font_color", color)
	add_theme_stylebox_override("panel", UiKit.panel_style(color))
	text_label.text = line.text
	text_label.visible_characters = 0
	_shown = 0.0
	# Logs read like a terminal
	var is_log: bool = line.who == "TIDEWARDEN"
	text_label.add_theme_color_override("font_color", UiKit.CYAN if is_log else UiKit.TEXT)

func is_typing() -> bool:
	return text_label.visible_characters >= 0 and text_label.visible_characters < text_label.text.length()

func _process(delta: float) -> void:
	if not visible:
		return
	if is_typing():
		_shown += delta * CHARS_PER_SECOND
		text_label.visible_characters = int(_shown)
		if text_label.visible_characters >= text_label.text.length():
			text_label.visible_characters = -1

func advance() -> void:
	if is_typing():
		text_label.visible_characters = -1
		return
	index += 1
	if index >= lines.size():
		visible = false
		finished.emit()
	else:
		_show_line()
