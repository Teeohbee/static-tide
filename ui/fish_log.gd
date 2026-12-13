class_name FishLog
extends PanelContainer
# The collection, as a field guide: a numbered list on the left (??? until caught), and the selected entry on the
# right, drawn large with its habitat, best size and Rui's note. Data shards sit at the end of the list.

var entries: Array = []
var selected := 0
var list_view: Control
var detail_view: Control
var title_label: Label
var progress_label: Label
var prompts: PromptBar
var _time := 0.0

# Kept so the ward's paging still works: one column, so up and down move one entry
var grid := {"columns": 1}

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(1140, 640)
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.RED, 0.95, 24.0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	box.add_child(head)
	title_label = UiKit.display("FISH LOG", 40, UiKit.BONE)
	head.add_child(title_label)
	var kana := UiKit.label("魚図鑑", 22, UiKit.RED, UiKit.DISPLAY_FONT)
	kana.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(kana)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	progress_label = UiKit.mono("", 22, UiKit.DIM)
	progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(progress_label)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 26)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	list_view = Control.new()
	list_view.custom_minimum_size = Vector2(400, 500)
	list_view.draw.connect(_draw_list)
	body.add_child(list_view)
	detail_view = Control.new()
	detail_view.custom_minimum_size = Vector2(640, 500)
	detail_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_view.draw.connect(_draw_detail)
	body.add_child(detail_view)
	prompts = PromptBar.new()
	prompts.align = HORIZONTAL_ALIGNMENT_RIGHT
	prompts.font_size = 20
	prompts.set_prompts([["D-PAD", "Browse"], ["B", "Close"]])
	box.add_child(prompts)
	visible = false

func open() -> void:
	entries = FishDb.all()
	selected = clampi(selected, 0, entries.size() - 1)
	var pct := int(100.0 * GameState.species_caught() / maxf(GameState.species_total(), 1))
	progress_label.text = "SPECIES %02d/%02d   DATA %d/%d   %d%%" % [GameState.species_caught(), GameState.species_total(), GameState.decoded.size(), FishDb.shard_ids().size(), pct]
	visible = true
	_time = 0.0

func _fish_count() -> int:
	var n := 0
	for f in entries:
		if f.kind == "fish":
			n += 1
	return n

func move(step: int) -> void:
	selected = wrapi(selected + signi(step), 0, entries.size())
	Audio.play_cue("ui_move")
	_time = 0.0

func _process(delta: float) -> void:
	if visible:
		_time += delta
		list_view.queue_redraw()
		detail_view.queue_redraw()

const LIST_ROWS := 11  # Rows on screen; the list scrolls to keep the selection in view

func _draw_list() -> void:
	var rows := mini(entries.size(), LIST_ROWS)
	var row_h := list_view.size.y / maxf(rows, 1)
	var first := clampi(selected - rows / 2, 0, entries.size() - rows)
	var fish_count := entries.filter(func(f): return f.kind == "fish").size()
	if first > 0:
		list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 40, -6), "^", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	if first + rows < entries.size():
		list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 40, list_view.size.y + 16), "v", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	for i in range(first, first + rows):
		var fish: Dictionary = entries[i]
		var known := GameState.caught.has(fish.id)
		var y := (i - first) * row_h
		var is_sel := i == selected
		if is_sel:
			list_view.draw_rect(Rect2(0, y + 2, list_view.size.x, row_h - 4), UiKit.RED)
		var ink := UiKit.INK if is_sel else (UiKit.BONE if known else UiKit.FAINT)
		var num := ("D%d" % (i - fish_count + 1)) if fish.kind == "data" else ("%02d" % (i + 1))
		list_view.draw_string(UiKit.MONO_FONT, Vector2(12, y + row_h * 0.66), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.INK if is_sel else UiKit.FAINT)
		var name: String = fish.name.to_upper() if known else "? ? ?"
		list_view.draw_string(UiKit.BOLD_FONT, Vector2(56, y + row_h * 0.7), name, HORIZONTAL_ALIGNMENT_LEFT, list_view.size.x - 100, mini(26, int(row_h * 0.75)), ink)
		if known and fish.kind == "fish":
			var c: Array = fish.color
			list_view.draw_rect(Rect2(list_view.size.x - 26, y + row_h / 2 - 6, 12, 12), UiKit.INK if is_sel else Color(c[0], c[1], c[2]))
		elif known and fish.kind == "data":
			list_view.draw_string(UiKit.MONO_FONT, Vector2(list_view.size.x - 40, y + row_h * 0.66), "OK" if GameState.decoded.has(fish.id) else "..", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)

func _draw_detail() -> void:
	if entries.is_empty():
		return
	var s := detail_view.size
	var fish: Dictionary = entries[selected]
	var known := GameState.caught.has(fish.id)
	detail_view.draw_rect(Rect2(0, 0, s.x, s.y), Color(1, 1, 1, 0.02))
	detail_view.draw_rect(Rect2(0, 0, s.x, s.y), UiKit.FAINT, false, 1.0)
	# The fish, large, with a grid behind it
	var art := Rect2(0, 0, s.x, 240)
	for gx in range(0, int(s.x), 40):
		detail_view.draw_line(Vector2(gx, 0), Vector2(gx, art.size.y), Color(1, 1, 1, 0.03), 1.0)
	for gy in range(0, int(art.size.y), 40):
		detail_view.draw_line(Vector2(0, gy), Vector2(s.x, gy), Color(1, 1, 1, 0.03), 1.0)
	var reveal := ease(clampf(_time / 0.3, 0, 1), 0.4)
	UiKit.draw_fish(detail_view, art.get_center() + Vector2((1.0 - reveal) * 30.0, sin(_time * 2.0) * 3.0), 300, fish, known)
	var x := 26.0
	var y := art.end.y + 50
	var title: String = fish.name.to_upper() if known else "UNKNOWN"
	detail_view.draw_string(UiKit.DISPLAY_FONT, Vector2(x, y), title, HORIZONTAL_ALIGNMENT_LEFT, s.x - 40, 34, UiKit.BONE if known else UiKit.FAINT)
	y += 40
	# Habitat line: where and when
	var where := []
	for spot in fish.spots:
		where.append(FishDb.SPOT_NAMES[spot].to_upper())
	var when: String = {"any": "ANY HOUR", "day": "DAY", "night": "NIGHT"}[fish.time]
	var habitat := "%s  //  %s" % [" + ".join(where), when]
	if fish.has("seasons"):
		habitat += "  //  " + " + ".join(fish.seasons.map(func(x): return Calendar.SEASON_NAMES[x].to_upper()))
	if fish.has("weather"):
		habitat += "  //  " + " + ".join(fish.weather.map(func(x): return Calendar.WEATHER_NAMES[x].to_upper()))
	if fish.kind == "data":
		habitat = "%s  //  DATA SHARD" % " + ".join(where)
	var habitat_size := 20 if habitat.length() <= 50 else 16
	detail_view.draw_string(UiKit.MONO_FONT, Vector2(x, y), habitat, HORIZONTAL_ALIGNMENT_LEFT, s.x - 40, habitat_size, UiKit.AMBER if known else UiKit.DIM)
	y += 34
	var text := ""
	if not known:
		text = "Not caught yet."
		if fish.kind == "data":
			text = "Something with a port on it is down there somewhere."
		elif fish.has("requires_flag"):
			text = "Rui might know something about this one."
		elif fish.get("heavy", false):
			text = "Not caught yet. Big, by the look of the snapped lines."
		elif fish.has("seasons"):
			text = "Not caught yet. Only around in %s." % " and ".join(fish.seasons.map(func(x): return Calendar.SEASON_NAMES[x]))
		elif fish.has("weather"):
			text = "Not caught yet. Only bites in %s." % " or ".join(fish.weather.map(func(x): return Calendar.WEATHER_NAMES[x].to_lower()))
	else:
		text = fish.desc
	_draw_wrapped(Vector2(x, y), s.x - 52, text, 26, UiKit.BONE if known else UiKit.DIM)
	if known:
		var entry: Dictionary = GameState.caught[fish.id]
		var stats := ""
		if fish.kind == "data":
			stats = "DECODED BY HEX" if GameState.decoded.has(fish.id) else "NOT DECODED  //  TAKE IT TO HEX"
		else:
			stats = "CAUGHT %d    RECORD %.2f KG %s" % [entry.count, entry.best, FishDb.star_text(FishDb.stars(fish, entry.best))]
		detail_view.draw_rect(Rect2(0, s.y - 52, s.x, 52), Color(0, 0, 0, 0.35))
		detail_view.draw_string(UiKit.MONO_FONT, Vector2(x, s.y - 18), stats, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.TEAL)

func _draw_wrapped(pos: Vector2, width: float, text: String, size: int, color: Color) -> void:
	var words := text.split(" ")
	var line := ""
	var y := pos.y
	for word in words:
		var test := (line + " " + word).strip_edges()
		if UiKit.BODY_FONT.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			detail_view.draw_string(UiKit.BODY_FONT, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			y += size * 1.15
			line = word
		else:
			line = test
	detail_view.draw_string(UiKit.BODY_FONT, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
