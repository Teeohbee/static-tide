class_name ColdOpenLog
extends Control
# The seawall's log typed over the cold open, in the terminal's mono, lower left

var lines_box: VBoxContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines_box = VBoxContainer.new()
	lines_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	lines_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lines_box.position = Vector2(72, -96)
	lines_box.add_theme_constant_override("separation", 10)
	add_child(lines_box)
	visible = false

func show_lines(lines: Array) -> void:
	while lines_box.get_child_count() < lines.size():
		var first := lines_box.get_child_count() == 0
		var label := UiKit.outline(UiKit.mono("", 26, UiKit.AMBER if first else UiKit.TEAL), 4)
		lines_box.add_child(label)
	for i in lines.size():
		(lines_box.get_child(i) as Label).text = lines[i]

func shown_text() -> String:
	return "\n".join(lines_box.get_children().map(func(l: Label) -> String: return l.text))

func clear() -> void:
	for child in lines_box.get_children():
		child.queue_free()
		lines_box.remove_child(child)
