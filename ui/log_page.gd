@abstract
class_name LogPage
extends HBoxContainer
# One page of the ship log: a list on the left, scrolling to keep the selection in view, and the selected entry on
# the right. A page's entries can carry a "group", which heads each run of them in the list.

const SELECTION := UiKit.AMBER
const LIST_ROWS := 11
const LIST_WIDTH := 390.0
const DETAIL_SIZE := Vector2(700, 540)
const DETAIL_MARGIN := Vector2(26, 16)
const SMALLEST_TYPE := 20
const SHRINK_STEP := 0.05

var entries: Array = []
var selected := 0
var list_view: Control
var detail_view: Control

func _init() -> void:
	add_theme_constant_override("separation", 26)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_view = Control.new()
	list_view.custom_minimum_size = Vector2(LIST_WIDTH, DETAIL_SIZE.y)
	list_view.draw.connect(_draw_list)
	add_child(list_view)
	detail_view = Control.new()
	detail_view.custom_minimum_size = DETAIL_SIZE
	detail_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_view.draw.connect(_draw_detail)
	add_child(detail_view)

@abstract func tab_title() -> String

@abstract func progress() -> String

@abstract func read_entries() -> Array

# What a page with nothing on it says
func empty_text() -> String:
	return ""

# The selected entry as blocks of type, top to bottom: {text, font, size, color, gap (below it)}
func detail_blocks() -> Array[Dictionary]:
	return []

func shown() -> void:
	entries = read_entries()
	select(selected)

func move(step: int) -> void:
	if entries.is_empty():
		return
	Audio.play_cue("ui_move")
	select(wrapi(selected + step, 0, entries.size()))

func select(index: int) -> void:
	selected = clampi(index, 0, maxi(entries.size() - 1, 0))
	_redraw()

func _redraw() -> void:
	list_view.queue_redraw()
	detail_view.queue_redraw()

static func block(text: String, font: Font, font_size: int, color: Color, gap := 10.0) -> Dictionary:
	return {"text": text, "font": font, "size": font_size, "color": color, "gap": gap}

static func heading(text: String) -> Dictionary:
	return block(text.to_upper(), UiKit.MONO_FONT, 20, UiKit.TEAL, 6.0)

# --- The list ---

# The list with a heading row before each run of entries that share a group: {heading} or {entry (its number)}
func list_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var group := ""
	for i in entries.size():
		var entry_group: String = entries[i].get("group", "")
		if entry_group != group:
			group = entry_group
			rows.append({"heading": group})
		rows.append({"entry": i})
	return rows

static func first_row(focused: int, row_count: int) -> int:
	@warning_ignore("integer_division")
	return clampi(focused - LIST_ROWS / 2, 0, maxi(row_count - LIST_ROWS, 0))

func draw_scroll_marks(first: int, row_count: int) -> void:
	if first > 0:
		list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 14, -6), "^", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	if first + LIST_ROWS < row_count:
		list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 14, list_view.size.y + 16), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)

func _draw_list() -> void:
	var rows := list_rows()
	var row_h := list_view.size.y / LIST_ROWS
	var first := first_row(rows.find_custom(func(row: Dictionary) -> bool: return row.get("entry", -1) == selected), rows.size())
	draw_scroll_marks(first, rows.size())
	for i in range(first, mini(first + LIST_ROWS, rows.size())):
		var y := (i - first) * row_h
		if rows[i].has("heading"):
			_draw_fitted(String(rows[i].heading).to_upper(), Vector2(0, y + row_h * 0.72), UiKit.MONO_FONT, 20, UiKit.TEAL, list_view.size.x)
			continue
		var entry: Dictionary = entries[rows[i].entry]
		var is_selected: bool = rows[i].entry == selected
		if is_selected:
			list_view.draw_rect(Rect2(0, y + 2, list_view.size.x, row_h - 4), SELECTION)
		var mark: String = entry.get("mark", "")
		var mark_width := UiKit.MONO_FONT.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_draw_fitted(entry.title, Vector2(12, y + row_h * 0.7), UiKit.BOLD_FONT, 26, UiKit.INK if is_selected else UiKit.BONE,
			list_view.size.x - 36 - mark_width)
		list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 12 - mark_width, y + row_h * 0.68), mark,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.INK if is_selected else UiKit.DIM)

func _draw_fitted(text: String, at: Vector2, font: Font, font_size: int, color: Color, width: float) -> void:
	while font_size > SMALLEST_TYPE and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	list_view.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)

# --- The entry ---

static func block_size(item: Dictionary, type_scale: float) -> int:
	return maxi(roundi(item.size * type_scale), SMALLEST_TYPE)

static func block_height(item: Dictionary, width: float, type_scale: float) -> float:
	return (item.font as Font).get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, width,
		block_size(item, type_scale)).y + item.gap * minf(type_scale, 1.0)

static func blocks_height(blocks: Array[Dictionary], width: float, type_scale: float) -> float:
	var height := 0.0
	for item in blocks:
		height += block_height(item, width, type_scale)
	return height

# The player's text size, or as near to it as leaves the whole entry on the page
static func type_scale_to_fit(blocks: Array[Dictionary], area: Vector2) -> float:
	var type_scale := UiKit.text_scale
	while type_scale > SHRINK_STEP and blocks_height(blocks, area.x, type_scale) > area.y:
		type_scale -= SHRINK_STEP
	return type_scale

func draw_detail_frame() -> void:
	var frame := Rect2(Vector2.ZERO, detail_view.size)
	detail_view.draw_rect(frame, Color(1, 1, 1, 0.02))
	detail_view.draw_rect(frame, UiKit.FAINT, false, 1.0)

func _draw_detail() -> void:
	draw_detail_frame()
	var blocks: Array[Dictionary] = [block(empty_text(), UiKit.BODY_FONT, 26, UiKit.DIM)]
	if not entries.is_empty():
		blocks = detail_blocks()
	var area := detail_view.size - DETAIL_MARGIN * 2.0
	var type_scale := type_scale_to_fit(blocks, area)
	var y := DETAIL_MARGIN.y
	for item in blocks:
		var font: Font = item.font
		var font_size := block_size(item, type_scale)
		detail_view.draw_multiline_string(font, Vector2(DETAIL_MARGIN.x, y + font.get_ascent(font_size)), item.text,
			HORIZONTAL_ALIGNMENT_LEFT, area.x, font_size, -1, item.color)
		y += block_height(item, area.x, type_scale)
