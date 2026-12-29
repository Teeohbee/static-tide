class_name ChoiceMenu
extends PanelContainer
# A list of choices with a header strip: up and down to move, act to pick, back to leave. The chosen row fills
# amber whatever the menu's edge colour; an option can carry a "desc" shown under the list, and "enabled": false
# with a "why". Past VISIBLE_ROWS it scrolls.

signal chosen(id: String)

var title_label: Label
var sub_label: Label
var list: VBoxContainer
var desc_label: Label
var prompts: PromptBar
const ROW_HEIGHT := 48
const COMPACT_ROW_HEIGHT := 40  # A long menu's rows, so it still fits an 800-line screen with no scrolling
const ROOMY_ROWS := 9
const VISIBLE_ROWS := 9  # More than this scroll, with arrows
const MAX_HEIGHT := 720.0
const EXIT_SECONDS := 0.12
const REPLACE_FROM := 0.45  # A menu that replaces one starts this far into its entrance
const SELECTION := UiKit.AMBER
const ARROW_HEIGHT := 14.0

var options: Array = []  # [{id, text, enabled, desc, value}]
var selected := 0
var accent := UiKit.AMBER
var rows: Array[Control] = []
var _time := 0.0
var _enter := 1.0
var docked_right := false  # Beside whoever you're talking to, rather than over them
const DOCK_MARGIN := 64
var _leaving := -1.0  # Seconds into the exit, or -1 when not leaving
var _first := 0
var _arrow_up: Control
var _arrow_down: Control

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
	_arrow_up = _arrow(true)
	box.add_child(_arrow_up)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	box.add_child(list)
	_arrow_down = _arrow(false)
	box.add_child(_arrow_down)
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
	set_anchors_preset(Control.PRESET_CENTER_RIGHT if on else Control.PRESET_CENTER)
	offset_left = -DOCK_MARGIN if on else 0.0
	offset_right = offset_left
	offset_top = 0.0
	offset_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN if on else Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

func open(title: String, p_options: Array, edge := UiKit.AMBER, subtitle := "") -> void:
	_apply_text_size()
	var was_open := is_open()
	var same := was_open and title.to_upper() == title_label.text
	title_label.text = title.to_upper()
	sub_label.text = subtitle
	sub_label.visible = subtitle != ""
	accent = edge
	title_label.add_theme_color_override("font_color", edge)
	add_theme_stylebox_override("panel", UiKit.panel_style(edge, 0.94))
	options = p_options
	selected = 0
	_first = 0
	while selected < options.size() - 1 and not options[selected].get("enabled", true):
		selected += 1
	visible = true
	_leaving = -1.0
	if not same:  # Reopening the same menu (a tab, a pick) stays put; a new one over an old one dips
		_enter = maxf(_enter, REPLACE_FROM) if was_open else 0.0
		modulate.a = _enter
	_make_room_for_descriptions()
	_build_rows()
	_scroll_to_selection()

func is_open() -> bool:
	return visible and _leaving < 0.0

func _apply_text_size() -> void:
	custom_minimum_size.x = 620 * UiKit.text_scale
	sub_label.add_theme_font_size_override("font_size", UiKit.px(18))
	title_label.add_theme_font_size_override("font_size", UiKit.px(34))
	desc_label.add_theme_font_size_override("font_size", UiKit.px(24))
	desc_label.custom_minimum_size.x = 560 * UiKit.text_scale
	prompts.font_size = UiKit.px(20)

# Bigger text shows fewer rows at once, so the menu still fits the screen
func visible_rows() -> int:
	return floori(VISIBLE_ROWS / UiKit.text_scale)

func row_font_size() -> int:
	return UiKit.px(30)

func scrolls() -> bool:
	return options.size() > visible_rows()

func first_row() -> int:
	return _first

func more_above() -> bool:
	return scrolls() and _first > 0

func more_below() -> bool:
	return scrolls() and _first + visible_rows() < options.size()

func selection_colour() -> Color:
	return SELECTION

# Why a row can't be picked, or what it does: shown under the list
static func reason(option: Dictionary) -> String:
	return option.get("why", option.get("desc", "")) if not option.get("enabled", true) else option.get("desc", "")

func _arrow(up: bool) -> Control:
	var arrow := Control.new()
	arrow.custom_minimum_size = Vector2(0, ARROW_HEIGHT)
	arrow.draw.connect(func() -> void:
		if not (more_above() if up else more_below()):
			return
		var c := arrow.size.x * 0.5
		var tip := 2.0 if up else ARROW_HEIGHT - 2.0
		var base := ARROW_HEIGHT - 2.0 if up else 2.0
		arrow.draw_colored_polygon(PackedVector2Array([Vector2(c, tip), Vector2(c + 10, base), Vector2(c - 10, base)]), accent))
	return arrow

func _scroll_to_selection() -> void:
	if not scrolls():
		_first = 0
	elif selected < _first:
		_first = selected
	elif selected >= _first + visible_rows():
		_first = selected - visible_rows() + 1
	_arrow_up.visible = scrolls()
	_arrow_down.visible = scrolls()
	_arrow_up.queue_redraw()
	_arrow_down.queue_redraw()

func _build_rows() -> void:
	list.add_theme_constant_override("separation", 4 if options.size() <= ROOMY_ROWS else 0)
	for child in list.get_children():
		child.queue_free()
	rows.clear()
	for i in mini(options.size(), visible_rows()):
		var row := Control.new()
		row.custom_minimum_size = Vector2(560, ROW_HEIGHT if options.size() <= ROOMY_ROWS else COMPACT_ROW_HEIGHT) * UiKit.text_scale
		row.draw.connect(_draw_row.bind(row, i))
		list.add_child(row)
		rows.append(row)
	_refresh()

# Room for the longest description, so the menu doesn't resize as you move
func _make_room_for_descriptions() -> void:
	var font := desc_label.get_theme_font("font")
	var font_size := desc_label.get_theme_font_size("font_size")
	var width := maxf(desc_label.custom_minimum_size.x, custom_minimum_size.x - get_theme_stylebox("panel").get_minimum_size().x)
	var lines := 0
	for option: Dictionary in options:
		var text := reason(option)
		if text != "":
			var height := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y
			lines = maxi(lines, roundi(height / font.get_height(font_size)))
	var spacing := desc_label.get_theme_constant("line_spacing")
	desc_label.custom_minimum_size.y = lines * font.get_height(font_size) + maxi(lines - 1, 0) * spacing
	desc_label.visible = lines > 0

func _refresh() -> void:
	for row in rows:
		row.queue_redraw()
	var desc: String = reason(options[selected]) if not options.is_empty() else ""
	desc_label.text = desc

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _leaving >= 0.0:
		_leaving += delta
		var t := clampf(_leaving / EXIT_SECONDS, 0.0, 1.0)
		modulate.a = 1.0 - ease(t, 0.4)
		scale = Vector2.ONE * lerpf(1.0, 0.96, ease(t, 0.4))
		pivot_offset = size / 2.0
		if t >= 1.0:
			visible = false
			_leaving = -1.0
		return
	if _enter < 1.0:
		_enter = minf(_enter + delta * 6.0, 1.0)
		modulate.a = _enter
		scale = Vector2.ONE * lerpf(0.96, 1.0, ease(_enter, 0.4))
		pivot_offset = size / 2.0
		for row in rows:
			row.queue_redraw()

func _draw_row(row: Control, slot: int) -> void:
	var i := _first + slot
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
		row.draw_rect(Rect2(0, 0, s.x * slide, s.y), SELECTION if enabled else UiKit.DIM)
	var ink := UiKit.INK if is_sel else (UiKit.BONE if enabled else UiKit.DIM)
	row.draw_string(UiKit.MONO_FONT, Vector2(12, s.y * 0.66), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(18), UiKit.INK if is_sel else UiKit.FAINT)
	row.draw_string(UiKit.BOLD_FONT, Vector2(UiKit.px(56), s.y * 0.7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, row_font_size(), ink)
	var right := s.x - 14
	if option.has("meter"):
		var meter: Array = option.meter
		right -= UiKit.draw_meter(row, right, s.y * 0.5, meter[0], meter[1], meter[2], 9.0 * UiKit.text_scale, UiKit.INK if is_sel else UiKit.AMBER) + 12
	if value != "":
		var vw := UiKit.MONO_FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(22)).x
		row.draw_string(UiKit.MONO_FONT, Vector2(right - vw, s.y * 0.66), value, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(22), ink)

func move(step: int) -> void:
	selected = wrapi(selected + step, 0, options.size())
	Audio.play_cue("ui_move")
	_scroll_to_selection()
	_refresh()

# Puts the highlight on a row without a sound, to keep your place when a menu reopens
func select(i: int) -> void:
	selected = clampi(i, 0, options.size() - 1)
	_scroll_to_selection()
	_refresh()

func pick() -> void:
	var option: Dictionary = options[selected]
	if option.get("enabled", true):
		Audio.play_cue("ui_select")
		chosen.emit(option.id)
	else:
		Audio.play_cue("ui_deny")

# fade false hides at once, for a handover to another screen (the log, dialogue) the fade would sit over
func close(fade := true) -> void:
	if not fade:
		visible = false
		_leaving = -1.0
	elif is_open():
		_leaving = 0.0
