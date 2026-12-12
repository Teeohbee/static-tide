class_name FishLog
extends PanelContainer
# The collection: every fish, ??? until caught, then its best size and Rui's note. Data shards below.

var grid: GridContainer
var detail_label: Label
var title_label: Label
var entries: Array = []
var selected := 0
var cells: Array[Label] = []

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(1000, 560)
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PINK, 0.92))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	title_label = UiKit.label("", 32, UiKit.PINK)
	box.add_child(title_label)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	detail_label = UiKit.label("", 24)
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.custom_minimum_size = Vector2(950, 130)
	box.add_child(detail_label)
	box.add_child(UiKit.label("(D-pad) Browse    (B) Close", 18, UiKit.DIM))
	visible = false

func open() -> void:
	entries = FishDb.all()
	title_label.text = "Fish log   %d / %d species    Data %d / 3 decoded" % [
		GameState.species_caught(), GameState.species_total(), GameState.decoded.size()]
	for child in grid.get_children():
		child.queue_free()
	cells.clear()
	for fish in entries:
		var known := GameState.caught.has(fish.id)
		var text: String = fish.name if known else "???"
		if fish.kind == "data":
			text = ("[data] " + fish.name) if known else "[data] ???"
		var cell := UiKit.label(text, 24, UiKit.TEXT if known else UiKit.DIM)
		cell.custom_minimum_size = Vector2(225, 0)
		grid.add_child(cell)
		cells.append(cell)
	selected = clampi(selected, 0, entries.size() - 1)
	visible = true
	_refresh()

func move(step: int) -> void:
	selected = wrapi(selected + step, 0, entries.size())
	_refresh()

func _refresh() -> void:
	for i in cells.size():
		var known := GameState.caught.has(entries[i].id)
		var base := UiKit.TEXT if known else UiKit.DIM
		cells[i].add_theme_color_override("font_color", UiKit.CYAN if i == selected else base)
	var fish: Dictionary = entries[selected]
	if not GameState.caught.has(fish.id):
		var when: String = {"any": "any time", "day": "by day", "night": "at night"}[fish.time]
		var where := []
		for spot in fish.spots:
			where.append(FishDb.SPOT_NAMES[spot])
		detail_label.text = "Not caught yet. Bites at the %s, %s." % [" or ".join(where), when]
		if fish.kind == "data":
			detail_label.text = "Something with a port on it is down there somewhere."
		if fish.has("requires_flag"):
			detail_label.text = "Rui might know something about this one."
		return
	var entry: Dictionary = GameState.caught[fish.id]
	if fish.kind == "data":
		var state := "Decoded by Hex." if GameState.decoded.has(fish.id) else "Not decoded yet. Take it to Hex."
		detail_label.text = "%s\n%s" % [fish.desc, state]
	else:
		detail_label.text = "%s\nCaught %d    Best %.2f kg" % [fish.desc, entry.count, entry.best]
