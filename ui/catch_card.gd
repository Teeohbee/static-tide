class_name CatchCard
extends PanelContainer
# The reveal when something comes out of the water: the fish drawn large and glowing, its name in poster type,
# the weight as a big readout, a red NEW ENTRY stamp the first time. Data catches come up as a terminal dump.

var fish: Dictionary = {}
var weight := 0.0
var is_new := false
var result: Dictionary = {}  # From GameState.land_catch: stars, record, xp, rank_up
var art: Control
var tag_label: Label
var name_label: Label
var weight_label: Label
var detail_label: Label
var desc_label: Label
var prompts: PromptBar
var _time := 0.0

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(1000, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	add_child(row)
	art = Control.new()
	art.custom_minimum_size = Vector2(380, 300)
	art.draw.connect(_draw_art)
	row.add_child(art)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	tag_label = UiKit.mono("", 20, UiKit.RED)
	box.add_child(tag_label)
	name_label = UiKit.display("", 44)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(520, 0)
	box.add_child(name_label)
	weight_label = UiKit.mono("", 56, UiKit.BONE)
	box.add_child(weight_label)
	detail_label = UiKit.bold("", 26, UiKit.AMBER)
	box.add_child(detail_label)
	desc_label = UiKit.label("", 26, UiKit.BONE)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(520, 0)
	box.add_child(desc_label)
	prompts = PromptBar.new()
	prompts.align = HORIZONTAL_ALIGNMENT_LEFT
	prompts.font_size = 20
	prompts.set_prompts([["A", "Keep fishing"]])
	box.add_child(prompts)
	visible = false

func show_catch(p_fish: Dictionary, p_weight: float, p_is_new: bool, p_result: Dictionary = {}) -> void:
	fish = p_fish
	weight = p_weight
	is_new = p_is_new
	result = p_result
	_time = 0.0
	var c: Array = fish.color
	var color := Color(c[0], c[1], c[2])
	var is_data: bool = fish.kind == "data"
	name_label.text = fish.name.to_upper()
	name_label.add_theme_color_override("font_color", UiKit.GREEN if is_data else UiKit.BONE)
	if is_data:
		tag_label.text = "DATA RECOVERED  //  %s" % fish.id.to_upper()
		tag_label.add_theme_color_override("font_color", UiKit.GREEN)
		weight_label.text = "%04X:%04X" % [hash(fish.id) & 0xFFFF, int(weight * 1000) & 0xFFFF]
		weight_label.add_theme_color_override("font_color", UiKit.GREEN)
		detail_label.text = "Take it to Hex at the Storm Drain."
	else:
		var stars := FishDb.stars(fish, weight)
		var tag := "NEW ENTRY" if is_new else ("NEW RECORD" if result.get("record", false) else "LOGGED")
		tag_label.text = "CATCH  //  %s  //  +%d XP" % [tag, result.get("xp", 0)]
		tag_label.add_theme_color_override("font_color", UiKit.RED if is_new or result.get("record", false) else UiKit.DIM)
		weight_label.text = "%.2f KG  %s" % [weight, FishDb.star_text(stars)]
		weight_label.add_theme_color_override("font_color", UiKit.BONE)
		if fish.value == 0:
			detail_label.text = "You let it swim away."
		else:
			var grade := "" if stars == 0 else "%s  //  " % FishDb.STAR_NAMES[stars]
			detail_label.text = "%sWorth %d CR at Rui's" % [grade, GameState.sale_price({"id": fish.id, "weight": weight})]
	desc_label.text = fish.desc
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.GREEN if is_data else color, 0.95, 22.0))
	visible = true
	pivot_offset = size / 2.0

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var pop := ease(clampf(_time / 0.35, 0.0, 1.0), 0.3)
	scale = Vector2.ONE * lerpf(0.85, 1.0, pop)
	modulate.a = pop
	pivot_offset = size / 2.0
	art.queue_redraw()

func _draw_art() -> void:
	if fish.is_empty():
		return
	var s := art.size
	var c: Array = fish.color
	var color := Color(c[0], c[1], c[2])
	var is_data: bool = fish.kind == "data"
	# A backdrop: concentric rings like sonar, and a measuring rule underneath
	var center := s / 2.0
	for i in 4:
		var r := 60.0 + i * 38.0 + fmod(_time * 30.0, 38.0)
		art.draw_arc(center, r, 0, TAU, 48, Color(color.r, color.g, color.b, 0.12 * (1.0 - i / 4.0)), 1.5)
	var wiggle := Vector2(0, sin(_time * 3.0) * 4.0)
	UiKit.draw_fish(art, center + wiggle, s.x * 0.78, fish)
	var rule_y := s.y - 26
	art.draw_line(Vector2(20, rule_y), Vector2(s.x - 20, rule_y), UiKit.FAINT, 1.0)
	for i in 11:
		var x := 20 + (s.x - 40) * i / 10.0
		art.draw_line(Vector2(x, rule_y), Vector2(x, rule_y - (10 if i % 5 == 0 else 5)), UiKit.FAINT, 1.0)
	if is_data:
		# Scrolling hex dump behind the chip
		for row in 6:
			var line := ""
			for k in 6:
				line += "%02X " % ((((hash(fish.id) >> (k + row)) + int(_time * 8.0) * (row + 1))) % 256)
			art.draw_string(UiKit.MONO_FONT, Vector2(16, 26 + row * 22), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(UiKit.GREEN, 0.35))
	var record: bool = result.get("record", false)
	if (is_new or record) and not is_data:
		# The stamp: slams in a beat after the card
		var t := clampf((_time - 0.35) / 0.15, 0.0, 1.0)
		if t > 0.0:
			art.draw_set_transform(Vector2(s.x - 110, 46), -0.18, Vector2.ONE * lerpf(1.8, 1.0, t))
			var text := "NEW ENTRY" if is_new else "RECORD"
			var w := UiKit.DISPLAY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			art.draw_rect(Rect2(-w / 2 - 12, -24, w + 24, 40), Color(UiKit.RED, 0.15 * t))
			art.draw_rect(Rect2(-w / 2 - 12, -24, w + 24, 40), Color(UiKit.RED, t), false, 3.0)
			art.draw_string(UiKit.DISPLAY_FONT, Vector2(-w / 2, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(UiKit.RED, t))
			art.draw_set_transform(Vector2.ZERO)
