class_name CatchCard
extends Control
# The reveal once a catch is on deck: a cut-corner card in the fish's colour, the fish drawn large, its name in
# poster type, the weight counting up from nothing with the best before it underneath, its stars stamping in one
# by one with a rising chime each, and a red stamp for a new entry or a record. Under it, what it's worth and how
# full the cooler is. After the tenth of a kind it's one compact row instead (ReelApp.COMPACT_AFTER).
# FishMode shows it with ReelApp.last_catch when the lift is done; it times its own beats from there.

const WIDTH := 880.0
const HEIGHT := 330.0
const COMPACT_SIZE := Vector2(720, 76)
const COUNT_SECONDS := 0.5  # The weight counting up
const FIRST_STAR_AT := 0.55
const STAR_GAP := 0.2
const STAMP_GAP := 0.25  # After the last star (or the count, with none)
const STAMP_TILT := -0.14
const STAR_RADIUS := 15.0

var landed: Dictionary = {}  # ReelApp.last_catch
var fx: ScreenFx  # For the record stamp's glitch; the ward sets it
var stars := 0
var time := 0.0
var _beats_played := 0  # Stars and the stamp whose sound has played

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func show_catch(p_landed: Dictionary) -> void:
	landed = p_landed
	stars = FishDb.stars(landed.fish, landed.weight)
	time = 0.0
	_beats_played = 0
	visible = true
	queue_redraw()

func close() -> void:
	visible = false
	landed = {}

func is_compact() -> bool:
	return landed.get("compact", false)

func stamp_text() -> String:
	if landed.get("is_record", false):
		return "NEW RECORD"
	if landed.get("is_new", false):
		return "NEW ENTRY"
	return ""

func star_at(index: int) -> float:
	return FIRST_STAR_AT + index * STAR_GAP

func stamp_at() -> float:
	return (star_at(stars - 1) if stars > 0 else COUNT_SECONDS) + STAMP_GAP

# The weight shown now: counting up from zero over COUNT_SECONDS, or all at once on a compact card
func shown_weight() -> float:
	if is_compact():
		return landed.weight
	return landed.weight * ease(clampf(time / COUNT_SECONDS, 0.0, 1.0), 0.4)

func _process(delta: float) -> void:
	if not visible or landed.is_empty():
		return
	time += delta
	_play_beats()
	queue_redraw()

# Each star stamps with a chime a step higher than the last; the stamp lands with its own
func _play_beats() -> void:
	if is_compact():
		return
	while _beats_played < stars and time >= star_at(_beats_played):
		Audio.play_cue("star_%d" % (_beats_played + 1))
		_beats_played += 1
	if _beats_played == stars and stamp_text() != "" and time >= stamp_at():
		_beats_played += 1
		if landed.get("is_record", false):
			Audio.play_cue("record_sting")
			if fx != null:
				fx.glitch(0.4)
		else:
			Audio.play_cue("stamp")

func _draw() -> void:
	if landed.is_empty():
		return
	if is_compact():
		_draw_compact()
	else:
		_draw_card()

func _colour() -> Color:
	var c: Array = landed.fish.get("color", [0.8, 0.8, 0.8])
	return Color(c[0], c[1], c[2])

func _draw_card() -> void:
	var fish: Dictionary = landed.fish
	var colour := _colour()
	# Rises a little as it fades in
	var arrive := ease(clampf(time / 0.25, 0.0, 1.0), 0.3)
	var rect := Rect2(Vector2((size.x - WIDTH) * 0.5, size.y * 0.5 - HEIGHT * 0.5 + (1.0 - arrive) * 24.0), Vector2(WIDTH, HEIGHT))
	modulate.a = arrive
	draw_style_box(UiKit.panel_style(colour, 0.95, 22.0), rect)
	# The fish, large, in a glow of its own colour
	var art := Rect2(rect.position + Vector2(24, 30), Vector2(340, HEIGHT - 60))
	draw_circle(art.get_center(), 120.0, Color(colour.r, colour.g, colour.b, 0.08))
	UiKit.draw_fish(self, art.get_center() + Vector2(0, sin(time * 2.0) * 3.0), 300.0, fish)
	var x := rect.position.x + 390.0
	var y := rect.position.y + 52.0
	draw_string(UiKit.MONO_FONT, Vector2(x, y), "CATCH  //  %s" % _count_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.DIM)
	y += 52.0
	draw_string(UiKit.DISPLAY_FONT, Vector2(x, y), String(fish.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 420.0, 38, UiKit.BONE)
	y += 66.0
	draw_string(UiKit.MONO_FONT, Vector2(x, y), "%.2f KG" % shown_weight(), HORIZONTAL_ALIGNMENT_LEFT, -1, 54, UiKit.BONE)
	# The stars sit to the right of the weight, each stamping in on its beat
	var star_x := x + 250.0
	for i in 3:
		var at := star_at(i)
		var filled := i < stars and time >= at
		var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - (time - at) / 0.15) if filled else 1.0
		UiKit.draw_star(self, Vector2(star_x + i * 38.0, y - 18.0), STAR_RADIUS * pop, UiKit.AMBER if filled else UiKit.FAINT, filled)
	y += 32.0
	var best: float = landed.get("old_best", 0.0)
	if best > 0.0:
		draw_string(UiKit.MONO_FONT, Vector2(x, y), "BEST BEFORE  %.2f KG" % best, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.DIM)
	y += 40.0
	draw_string(UiKit.BOLD_FONT, Vector2(x, y), _worth_text(), HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 420.0, 24, UiKit.AMBER)
	y += 34.0
	draw_string(UiKit.MONO_FONT, Vector2(x, y), _cooler_text(), HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 420.0, 18,
		UiKit.RED if landed.get("released", false) else UiKit.DIM)
	_draw_stamp(rect)

func _draw_stamp(rect: Rect2) -> void:
	var text := stamp_text()
	if text == "" or time < stamp_at():
		return
	# Slams down from larger, then sits, rotated, over the card's top-right corner
	var t := clampf((time - stamp_at()) / 0.12, 0.0, 1.0)
	var scale_now := lerpf(1.8, 1.0, ease(t, 0.5))
	var font_size := 30
	var width := UiKit.DISPLAY_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var centre := rect.position + Vector2(WIDTH - 112.0, 30.0)
	draw_set_transform(centre, STAMP_TILT, Vector2.ONE * scale_now)
	var box := Rect2(Vector2(-width * 0.5 - 14.0, -26.0), Vector2(width + 28.0, 44.0))
	draw_rect(box, Color(UiKit.RED.r, UiKit.RED.g, UiKit.RED.b, 0.18 * t))
	draw_rect(box, Color(UiKit.RED.r, UiKit.RED.g, UiKit.RED.b, t), false, 3.0)
	draw_string(UiKit.DISPLAY_FONT, Vector2(-width * 0.5, 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(UiKit.RED.r, UiKit.RED.g, UiKit.RED.b, t))
	draw_set_transform(Vector2.ZERO)

func _draw_compact() -> void:
	var colour := _colour()
	var rect := Rect2(Vector2((size.x - COMPACT_SIZE.x) * 0.5, size.y * 0.72), COMPACT_SIZE)
	modulate.a = clampf(time / 0.15, 0.0, 1.0) * clampf((ReelApp.COMPACT_SECONDS - time) / 0.2, 0.0, 1.0)
	draw_style_box(UiKit.panel_style(colour, 0.92, 12.0), rect)
	UiKit.draw_fish(self, rect.position + Vector2(62, COMPACT_SIZE.y * 0.5), 84.0, landed.fish)
	var baseline := rect.position.y + COMPACT_SIZE.y * 0.5 + 10.0
	draw_string(UiKit.DISPLAY_FONT, Vector2(rect.position.x + 120, baseline), String(landed.fish.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 300, 24, UiKit.BONE)
	draw_string(UiKit.MONO_FONT, Vector2(rect.position.x + 440, baseline), "%.2f KG" % landed.weight, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiKit.BONE)
	for i in 3:
		UiKit.draw_star(self, Vector2(rect.end.x - 110 + i * 30.0, rect.get_center().y), 11.0, UiKit.AMBER if i < stars else UiKit.FAINT, i < stars)

func _count_text() -> String:
	var count: int = landed.get("count", 1)
	return "FIRST CAUGHT" if count <= 1 else "NO. %d" % count

func _worth_text() -> String:
	var fish: Dictionary = landed.fish
	if int(fish.get("value", 0)) == 0:
		return "You let it swim away."
	var grade := "" if stars == 0 else "%s  //  " % FishDb.STAR_NAMES[stars]
	return "%sWORTH %d CR AT RUI'S" % [grade, GameState.sale_price({"id": fish.id, "weight": landed.weight})]

func _cooler_text() -> String:
	if landed.get("released", false):
		return "THE COOLER'S FULL, SO IT GOES BACK."
	return "COOLER  %d/%d" % [GameState.cooler.size(), GameState.cooler_slots()]
