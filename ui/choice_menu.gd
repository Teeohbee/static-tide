class_name ChoiceMenu
extends PanelContainer
# A short list of choices with a header strip: up and down to move, act to pick, back to leave. The chosen row
# fills with the accent colour; an option can carry a "desc" shown under the list, and "enabled": false.

signal chosen(id: String)

var title_label: Label
var sub_label: Label
var list: VBoxContainer
var desc_label: Label
var prompts: PromptBar
const ROW_HEIGHT := 48
const COMPACT_ROW_HEIGHT := 40  # A long menu's rows, so it still fits an 800-line screen with no scrolling
const ROOMY_ROWS := 9

var options: Array = []  # [{id, text, enabled, desc, value}]
var selected := 0
var accent := UiKit.AMBER
var rows: Array[Control] = []
var _time := 0.0
var _enter := 1.0
var docked_right := false  # Beside whoever you're talking to, rather than over them
const DOCK_MARGIN := 64

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(620, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	sub_label = UiKit.mono("", 18, UiKit.DIM)
	box.add_child(sub_label)
	title_label = UiKit.display("", 34, UiKit.AMBER)
	box.add_child(title_label)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	box.add_child(list)
	desc_label = UiKit.label("", 24, UiKit.DIM)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(560, 0)
	box.add_child(desc_label)
	prompts = PromptBar.new()
	prompts.align = HORIZONTAL_ALIGNMENT_LEFT
	prompts.font_size = 20
	prompts.set_prompts([["A", "Choose"], ["B", "Back"]])
	box.add_child(prompts)
	visible = false

func dock_right(on: bool) -> void:
	docked_right = on
	if on:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, DOCK_MARGIN)
		grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

func open(title: String, p_options: Array, edge := UiKit.AMBER, subtitle := "") -> void:
	title_label.text = title.to_upper()
	sub_label.text = subtitle
	sub_label.visible = subtitle != ""
	accent = edge
	title_label.add_theme_color_override("font_color", edge)
	add_theme_stylebox_override("panel", UiKit.panel_style(edge, 0.94))
	options = p_options
	selected = 0
	while selected < options.size() - 1 and not options[selected].get("enabled", true):
		selected += 1
	visible = true
	_enter = 0.0
	_build_rows()

func _build_rows() -> void:
	list.add_theme_constant_override("separation", 4 if options.size() <= ROOMY_ROWS else 0)
	for child in list.get_children():
		child.queue_free()
	rows.clear()
	for i in options.size():
		var row := Control.new()
		row.custom_minimum_size = Vector2(560, ROW_HEIGHT if options.size() <= ROOMY_ROWS else COMPACT_ROW_HEIGHT)
		row.draw.connect(_draw_row.bind(row, i))
		list.add_child(row)
		rows.append(row)
	_refresh()

func _refresh() -> void:
	for row in rows:
		row.queue_redraw()
	var desc: String = options[selected].get("desc", "") if not options.is_empty() else ""
	desc_label.text = desc
	desc_label.visible = desc != ""

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _enter < 1.0:
		_enter = minf(_enter + delta * 6.0, 1.0)
		modulate.a = _enter
		scale = Vector2.ONE * lerpf(0.96, 1.0, ease(_enter, 0.4))
		pivot_offset = size / 2.0
		for row in rows:
			row.queue_redraw()

func _draw_row(row: Control, i: int) -> void:
	if i >= options.size():
		return
	var option: Dictionary = options[i]
	var enabled: bool = option.get("enabled", true)
	var is_sel := i == selected
	var s := row.size
	var text: String = option.text.to_upper()
	var value: String = option.get("value", "")
	if is_sel:
		var slide := ease(_enter, 0.3)
		row.draw_rect(Rect2(0, 0, s.x * slide, s.y), accent if enabled else UiKit.FAINT)
	var ink := UiKit.INK if is_sel else (UiKit.BONE if enabled else UiKit.FAINT)
	row.draw_string(UiKit.MONO_FONT, Vector2(12, s.y * 0.66), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.INK if is_sel else UiKit.FAINT)
	row.draw_string(UiKit.BOLD_FONT, Vector2(56, s.y * 0.7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
	if value != "":
		var vw := UiKit.MONO_FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		row.draw_string(UiKit.MONO_FONT, Vector2(s.x - vw - 14, s.y * 0.66), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	if not enabled and not is_sel:
		row.draw_line(Vector2(56, s.y * 0.52), Vector2(56 + UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, s.y * 0.52), UiKit.FAINT, 1.5)

func move(step: int) -> void:
	selected = wrapi(selected + step, 0, options.size())
	Audio.play_cue("ui_move")
	_refresh()

# Puts the highlight on a row without a sound, to keep your place when a menu reopens
func select(i: int) -> void:
	selected = clampi(i, 0, options.size() - 1)
	_refresh()

func pick() -> void:
	var option: Dictionary = options[selected]
	if option.get("enabled", true):
		Audio.play_cue("ui_select")
		chosen.emit(option.id)
	else:
		Audio.play_cue("ui_deny")

func close() -> void:
	visible = false
