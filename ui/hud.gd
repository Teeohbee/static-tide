class_name Hud
extends Control
# On screen while you're on the water: a readout block top left (where, when, money, cooler), the fish log
# as a row of cells top right, the button prompts along the bottom, comms toasts that slide in, and a place
# card when you pull up somewhere with a name.

const PLACE_KANA := {
	"canal": "ネオン運河", "market": "市場の桟橋", "drain": "第七排水口", "rui": "ルイの屋台", "hex": "ヘックス修理店",
	"arcade": "水没ゲームセンター", "floodgate": "水門", "estuary": "河口灯台",
	"saltlight": "塩光区", "washline": "物干し水路", "halcyon": "ハルシオン河口",
	"jetty": "市場の桟橋", "home": "家の桟橋", "rui_shop": "ルイの店",
}

var prompt_bar: PromptBar
var toast_text := ""
var _toast_t := 99.0
var _toast_len := 3.5
var place_name := ""
var place_kana := ""
var _place_t := 99.0
var _time := 0.0
var _shown_credits := 0.0

# Kept so older code and tests can still find these
var prompt_label: Label
var toast_label: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	prompt_bar = PromptBar.new()
	prompt_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_bar.offset_top = -78
	prompt_bar.offset_bottom = -34
	add_child(prompt_bar)
	prompt_label = Label.new()
	prompt_label.visible = false
	add_child(prompt_label)
	toast_label = Label.new()
	toast_label.visible = false
	add_child(toast_label)

func _process(delta: float) -> void:
	_time += delta
	_toast_t += delta
	_place_t += delta
	_shown_credits = move_toward(_shown_credits, GameState.credits, maxf(1.0, absf(GameState.credits - _shown_credits)) * delta * 6.0)
	queue_redraw()

func set_prompt(text: String) -> void:
	prompt_label.text = text
	if text == "":
		prompt_bar.set_prompts([])

func set_prompts(p: Array) -> void:
	prompt_label.text = UiKit.hint(p)
	prompt_bar.set_prompts(p)

func toast(text: String, seconds := 3.5) -> void:
	toast_label.text = text
	toast_text = text
	_toast_len = seconds
	_toast_t = 0.0

func show_place(id: String, title: String) -> void:
	if title == place_name and _place_t < 4.0:
		return
	place_name = title
	place_kana = PLACE_KANA.get(id, "")
	_place_t = 0.0

func _draw() -> void:
	var mono := UiKit.MONO_FONT
	var bold := UiKit.BOLD_FONT
	# --- Readout, top left ---
	var x := 34.0
	var y := 30.0
	# Dark gradient behind the readouts so they hold up over bright signs
	_shade(Rect2(0, 0, 480, 220), true)
	_shade(Rect2(size.x - 380, 0, 380, 120), false)
	draw_rect(Rect2(x - 14, y - 6, 4, 136), UiKit.RED)
	var date := "%s  //  DAY %02d" % [Calendar.date_text(GameState.day).to_upper(), GameState.day]
	if Calendar.is_festival(GameState.day):
		date = "LANTERN NIGHT  //  DAY %02d" % GameState.day
	draw_string(mono, Vector2(x, y + 14), date, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.AMBER if Calendar.is_festival(GameState.day) else UiKit.DIM)
	var h := int(GameState.hour)
	var m := int((GameState.hour - h) * 60.0) / 10 * 10
	var colon := ":" if fmod(_time, 1.0) < 0.6 else " "
	draw_string(mono, Vector2(x - 2, y + 66), "%02d%s%02d" % [h, colon, m], HORIZONTAL_ALIGNMENT_LEFT, -1, 54, UiKit.BONE)
	var night := GameState.is_night()
	var tag := "NIGHT" if night else "DAY"
	var tag_col := UiKit.TEAL if night else UiKit.AMBER
	var tag_w := bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_rect(Rect2(x + 160, y + 30, tag_w + 16, 26), tag_col)
	draw_string(bold, Vector2(x + 168, y + 50), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.INK)
	var w := GameState.weather()
	draw_string(mono, Vector2(x + 160, y + 76), "%s  %d%%" % [Calendar.WEATHER_NAMES[w].to_upper(), roundi(Calendar.RAIN[w] * 100)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.TEAL if w == "storm" else UiKit.DIM)
	draw_string(bold, Vector2(x, y + 104), "%d CR" % roundi(_shown_credits), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UiKit.AMBER)
	var cooler := GameState.cooler.size()
	var cooler_col := UiKit.RED if GameState.cooler_full() else (UiKit.BONE if cooler > 0 else UiKit.FAINT)
	draw_string(bold, Vector2(x + 130, y + 104), "COOLER %d/%d" % [cooler, GameState.cooler_slots()], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, cooler_col)
	# Rank and its progress bar, and Rui's order if one is up
	var p := Angler.progress(GameState.xp)
	draw_string(mono, Vector2(x, y + 132), Angler.rank_name(GameState.xp).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.DIM)
	draw_rect(Rect2(x + 170, y + 122, 120, 6), UiKit.FAINT)
	draw_rect(Rect2(x + 170, y + 122, 120.0 * p.x / maxf(p.y, 1), 6), UiKit.TEAL)
	if not GameState.order.is_empty() and GameState.day <= int(GameState.order.due):
		var ready := GameState.can_fill_order()
		var order_text := "ORDER  %s  //  DAY %d" % [Orders.describe(GameState.order).to_upper(), int(GameState.order.due)]
		var ow := mono.get_string_size(order_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_rect(Rect2(x - 8, y + 139, ow + 16, 22), Color(0.0, 0.0, 0.02, 0.7))
		draw_string(mono, Vector2(x, y + 154), order_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiKit.AMBER if ready else UiKit.DIM)
	# --- Fish log cells, top right ---
	var fish_list := []
	for f in FishDb.all():
		if f.kind == "fish":
			fish_list.append(f)
	var cell := 18.0 if fish_list.size() <= 10 else 13.0
	var gap := 6.0 if fish_list.size() <= 10 else 4.0
	var right := size.x - 34.0
	var cx := right - fish_list.size() * (cell + gap)
	draw_string(mono, Vector2(cx, 44), "FISH LOG  %02d/%02d" % [GameState.species_caught(), GameState.species_total()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	for i in fish_list.size():
		var r := Rect2(cx + i * (cell + gap), 56 + (18.0 - cell) * 0.5, cell, cell)
		if GameState.caught.has(fish_list[i].id):
			var c: Array = fish_list[i].color
			draw_rect(r, Color(c[0], c[1], c[2]))
		else:
			draw_rect(r, UiKit.FAINT, false, 2.0)
	var shard_x := cx
	var shards := FishDb.shard_ids()
	for i in shards.size():
		var id: String = shards[i]
		var r := Rect2(shard_x + i * 26, 84, 20, 8)
		var col := UiKit.GREEN if GameState.decoded.has(id) else (UiKit.AMBER if GameState.caught.has(id) else UiKit.FAINT)
		draw_rect(r, col, GameState.caught.has(id))
	draw_string(mono, Vector2(shard_x + shards.size() * 26 + 6, 93), "DATA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.FAINT)
	# --- Toast: a comms strip that drops in from the top ---
	if _toast_t < _toast_len + 0.3:
		var t_in := clampf(_toast_t / 0.2, 0.0, 1.0)
		var t_out := clampf((_toast_len + 0.3 - _toast_t) / 0.3, 0.0, 1.0)
		var a := minf(t_in, t_out)
		var tw := minf(bold.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 60, size.x - 120)
		var tx := (size.x - tw) / 2.0
		var ty := lerpf(110, 150, ease(t_in, 0.4))
		draw_rect(Rect2(tx, ty, tw, 56), Color(0.02, 0.02, 0.04, 0.9 * a))
		draw_rect(Rect2(tx, ty, 6, 56), Color(UiKit.AMBER, a))
		draw_rect(Rect2(tx, ty + 55, tw * clampf(1.0 - _toast_t / _toast_len, 0, 1), 1), Color(UiKit.AMBER, 0.6 * a))
		draw_string(mono, Vector2(tx + 22, ty + 20), "COMMS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiKit.AMBER, a))
		draw_string(bold, Vector2(tx + 22, ty + 45), toast_text, HORIZONTAL_ALIGNMENT_LEFT, tw - 40, 26, Color(UiKit.BONE, a))
	# --- Place card, bottom left, when you arrive somewhere ---
	if _place_t < 3.2 and place_name != "":
		var a := clampf(_place_t / 0.25, 0, 1) * clampf((3.2 - _place_t) / 0.5, 0, 1)
		var slide := (1.0 - ease(clampf(_place_t / 0.35, 0, 1), 0.3)) * -40.0
		var py := size.y - 190
		draw_rect(Rect2(34 + slide, py, 60, 4), Color(UiKit.RED, a))
		draw_string(UiKit.DISPLAY_FONT, Vector2(34 + slide, py + 52), place_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(UiKit.BONE, a))
		draw_string(UiKit.DISPLAY_FONT, Vector2(36 + slide, py + 84), place_kana, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(UiKit.RED, a))

# A soft dark fade from one corner, drawn as a quad with per-vertex alpha
func _shade(r: Rect2, from_left: bool) -> void:
	var dark := Color(0, 0, 0.02, 0.62)
	var clear := Color(0, 0, 0.02, 0.0)
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var cols := PackedColorArray([dark, clear, clear, clear]) if from_left else PackedColorArray([clear, dark, clear, clear])
	draw_polygon(pts, cols)
