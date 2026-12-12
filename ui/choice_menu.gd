class_name ChoiceMenu
extends PanelContainer
# A short list of choices: up and down to move, act to pick, back to leave.

signal chosen(id: String)

var title_label: Label
var list: VBoxContainer
var options: Array = []  # [{id, text, enabled}]
var selected := 0

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(520, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	title_label = UiKit.label("", 30, UiKit.AMBER)
	box.add_child(title_label)
	list = VBoxContainer.new()
	box.add_child(list)
	box.add_child(UiKit.label("(A) Choose    (B) Back", 18, UiKit.DIM))
	visible = false

func open(title: String, p_options: Array, edge := UiKit.AMBER) -> void:
	title_label.text = title
	title_label.add_theme_color_override("font_color", edge)
	add_theme_stylebox_override("panel", UiKit.panel_style(edge))
	options = p_options
	selected = 0
	while selected < options.size() - 1 and not options[selected].get("enabled", true):
		selected += 1
	visible = true
	_refresh()

func _refresh() -> void:
	for child in list.get_children():
		child.queue_free()
	for i in options.size():
		var option: Dictionary = options[i]
		var marker := "> " if i == selected else "   "
		var color := UiKit.TEXT if option.get("enabled", true) else UiKit.DIM
		if i == selected:
			color = UiKit.CYAN
		list.add_child(UiKit.label(marker + option.text, 28, color))

func move(step: int) -> void:
	selected = wrapi(selected + step, 0, options.size())
	_refresh()

func pick() -> void:
	var option: Dictionary = options[selected]
	if option.get("enabled", true):
		chosen.emit(option.id)

func close() -> void:
	visible = false
