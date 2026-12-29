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

const TEXT := {
	"date": 20, "time": 54, "part_of_day": 40, "tag": 20, "weather": 20, "credits": 28, "cooler": 24, "log": 20, "lead": 24,
	"comms": 20, "toast": 26, "place": 40, "place_kana": 20,
}
const TOAST_FONT_SIZE: int = TEXT.toast
const PROMPT_FONT_SIZE := 24
const PROMPT_MARGIN := 34.0
const DIM_ALPHA := 0.3  # Under a menu, dialogue or the log: one thing to read at a time
const LEAD_MAX_WIDTH := 420.0
const DIM_RATE := 4.0
const PLACE_SECONDS := 3.2
const PLACE_READ := 1.0  # A place card up this long has been read; a toast then cuts it short
const TOAST_MAX_LINES := 3
const TOAST_LINE_HEIGHT := 30.0
const EXTRA_LINE_SECONDS := 1.5  # Each line past the first holds the toast this much longer, to read it

var prompt_bar: PromptBar
var toast_text := ""
var _toast_lines := PackedStringArray()
var _toast_t := 99.0
var _toast_len := 3.5
var place_name := ""
var place_kana := ""
var _place_t := 99.0
var _time := 0.0
var _shown_credits := 0.0
var credits_at_once := false  # Under a shop menu, which shows its own total: no counting up to it
var dimmed := false
var at_home := false  # No clock and no fishing: the part of the day stands for the hour
var _overlay: Control  # Toasts and the place card, over the readout
var lead: Dictionary = {}  # The ship log's next thing to do ({title, text}), under the fish log's cells
var _lead_is_stale := true
var readout: Control  # The readout and fish log, which step back under menus; toasts and the place card don't
var readout_visible := true  # Off while fishing: the frame is the water's, with only the prompts and the toasts
# Solid plates behind the readout and the fish log, so they read over a bright sign as well as over the dark
var _plate := UiKit.panel_style(UiKit.FAINT, PLATE_ALPHA, 12.0)
const PLATE_ALPHA := 0.78
const SECONDARY := Color(0.93, 0.9, 0.84, 0.7)  # Bone at 70%: the weather, an empty cooler

# Kept so older code and tests can still find these
var prompt_label: Label
var toast_label: Label

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	readout = Control.new()
	readout.set_anchors_preset(Control.PRESET_FULL_RECT)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.draw.connect(func() -> void:
		if readout_visible:
			_draw_readout_and_log(UiKit.MONO_FONT, UiKit.BOLD_FONT))
	add_child(readout)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(func() -> void: _draw_toast_and_place(UiKit.MONO_FONT, UiKit.BOLD_FONT))
	add_child(_overlay)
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

func _ready() -> void:
	GameState.changed.connect(_forget_lead)
	InputGlyphs.device_changed.connect(func(_mode: int) -> void: _fit_prompts())
	resized.connect(apply_text_size)
	apply_text_size()

func apply_text_size() -> void:
	_fit_prompts()
	_toast_lines = wrap_toast(toast_text, toast_text_width(_width()))

# The player's text size, or as near to it as leaves every prompt on the screen
func _fit_prompts() -> void:
	prompt_bar.font_size = UiKit.px(PROMPT_FONT_SIZE)
	while prompt_bar.font_size > PROMPT_FONT_SIZE and prompt_bar.total_width() > _width() - PROMPT_MARGIN * 2.0:
		prompt_bar.font_size -= 1
	prompt_bar.queue_redraw()

func _width() -> float:
	return size.x if size.x > 0.0 else 1280.0

func _forget_lead() -> void:
	_lead_is_stale = true

func _process(delta: float) -> void:
	if _lead_is_stale and is_visible_in_tree():
		lead = ShipLog.lead()
		_lead_is_stale = false
	_time += delta
	_toast_t += delta
	if not dimmed:
		_place_t += delta  # The place card waits for a menu or dialogue to close
	readout.modulate.a = move_toward(readout.modulate.a, DIM_ALPHA if dimmed else 1.0, DIM_RATE * delta)
	if credits_at_once:
		_shown_credits = GameState.credits
	else:
		_shown_credits = move_toward(_shown_credits, GameState.credits, maxf(1.0, absf(GameState.credits - _shown_credits)) * delta * 6.0)
	readout.queue_redraw()
	_overlay.queue_redraw()

static func part_of_day(hour: float) -> String:
	if hour < 10.0:
		return "MORNING"
	return "AFTERNOON" if hour < Clock.DUSK_START else "DUSK"

func _draw_at_home(mono: Font, bold: Font, x: float, y: float, weather_text: String) -> void:
	var k := UiKit.text_scale
	readout.draw_string(bold, Vector2(x, y + 54 * k), part_of_day(GameState.hour), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.part_of_day), UiKit.BONE)
	readout.draw_string(mono, Vector2(x, y + 78 * k), weather_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.weather), UiKit.TEAL if GameState.weather() == "storm" else SECONDARY)
	readout.draw_string(bold, Vector2(x, y + 106 * k), "%d CR" % shown_credits(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.credits), UiKit.AMBER)

# The credits the readout shows right now
func shown_credits() -> int:
	return roundi(_shown_credits)

func set_prompt(text: String) -> void:
	prompt_label.text = text
	if text == "":
		prompt_bar.set_prompts([])

func set_prompts(p: Array) -> void:
	prompt_label.text = UiKit.hint(p)
	if p == prompt_bar.prompts:
		return
	prompt_bar.set_prompts(p)
	_fit_prompts()

func toast(text: String, seconds := 3.5) -> void:
	toast_label.text = text
	toast_text = text
	var width := toast_text_width(_width())
	_toast_lines = wrap_toast(text, width)
	_toast_len = toast_seconds(text, seconds, width)
	_toast_t = 0.0
	if place_name != "" and _place_t < PLACE_READ:
		_place_t = -(_toast_len + 0.3)  # Barely seen or still waiting: it shows after this toast
	elif place_showing():
		_place_t = maxf(_place_t, PLACE_SECONDS - 0.3)

func toast_showing() -> bool:
	return _toast_t < _toast_len + 0.3

func place_showing() -> bool:
	return not dimmed and place_name != "" and _place_t >= 0.0 and _place_t < PLACE_SECONDS

# Room for the toast's words: the strip spans the screen less 60 px each side, the words 20 px inside that
static func toast_text_width(screen_width: float) -> float:
	return screen_width - 120.0 - 40.0

# Breaks a toast into lines at spaces, each no wider than width; a word too long for a line gets one to itself
static func wrap_toast(text: String, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var tried := word if line.is_empty() else line + " " + word
		if line.is_empty() or _toast_text_size(tried) <= width:
			line = tried
		else:
			lines.append(line)
			line = word
	if not line.is_empty():
		lines.append(line)
	return lines

static func toast_seconds(text: String, seconds: float, width: float) -> float:
	return maxf(seconds + EXTRA_LINE_SECONDS * maxi(0, wrap_toast(text, width).size() - 1), UiKit.seconds_to_read(text))

static func _toast_text_size(text: String) -> float:
	return UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TOAST_FONT_SIZE)).x

static func cooler_text() -> String:
	var text := "COOLER %d/%d" % [GameState.cooler.size(), GameState.cooler_slots()]
	return text + "  FULL" if GameState.cooler_full() else text

# A full cooler's readout breathes, so it reads as an alert without the red
static func full_pulse(time: float) -> float:
	return 0.55 + 0.45 * cos(time * TAU * 1.25)

func show_place(id: String, title: String) -> void:
	if title == place_name and _place_t < 4.0:
		return
	place_name = title
	place_kana = PLACE_KANA.get(id, "")
	_place_t = -(_toast_len + 0.3 - _toast_t) if toast_showing() else 0.0



# The readout top left and the fish log's cells top right
func _draw_readout_and_log(mono: Font, bold: Font) -> void:
	var k := UiKit.text_scale
	# --- Readout, top left ---
	var x := 34.0
	var y := 30.0
	var date := "%s  //  DAY %02d" % [Calendar.date_text(GameState.day).to_upper(), GameState.day]
	if Calendar.is_festival(GameState.day):
		date = "LANTERN NIGHT  //  DAY %02d" % GameState.day
	var w := GameState.weather()
	var weather_text: String = Calendar.WEATHER_NAMES[w].to_upper()
	if Calendar.RAIN[w] > 0.0:
		weather_text += "  %d%%" % roundi(Calendar.RAIN[w] * 100)
	var cooler := GameState.cooler.size()
	var cooler_line := cooler_text()
	var readout_right := maxf(maxf(x + mono.get_string_size(date, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.date)).x,
			x + 160 * k + mono.get_string_size(weather_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.weather)).x),
			x + 130 * k + bold.get_string_size(cooler_line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.cooler)).x)
	_plate.draw(readout.get_canvas_item(), Rect2(x - 24, y - 14, readout_right - x + 46, 152 * k))
	readout.draw_rect(Rect2(x - 14, y - 6, 4, 152 * k - 16), UiKit.RED)
	readout.draw_string(mono, Vector2(x, y + 14 * k), date, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.date), UiKit.AMBER if Calendar.is_festival(GameState.day) else SECONDARY)
	if at_home:
		_draw_at_home(mono, bold, x, y, weather_text)
		return
	var h := int(GameState.hour)
	@warning_ignore("integer_division")
	var m := int((GameState.hour - h) * 60.0) / 10 * 10
	var colon := ":" if fmod(_time, 1.0) < 0.6 else " "
	readout.draw_string(mono, Vector2(x - 2, y + 66 * k), "%02d%s%02d" % [h, colon, m], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.time), UiKit.BONE)
	var night := GameState.is_night()
	var tag := "NIGHT" if night else "DAY"
	var tag_col := UiKit.TEAL if night else UiKit.AMBER
	var tag_w := bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.tag)).x
	readout.draw_rect(Rect2(x + 160 * k, y + 30 * k, tag_w + 16, 26 * k), tag_col)
	readout.draw_string(bold, Vector2(x + 160 * k + 8, y + 50 * k), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.tag), UiKit.INK)
	readout.draw_string(mono, Vector2(x + 160 * k, y + 76 * k), weather_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.weather), UiKit.TEAL if w == "storm" else SECONDARY)
	readout.draw_string(bold, Vector2(x, y + 104 * k), "%d CR" % roundi(_shown_credits), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.credits), UiKit.AMBER)
	var cooler_col := Color(UiKit.RED, full_pulse(_time)) if GameState.cooler_full() else (UiKit.BONE if cooler > 0 else SECONDARY)
	readout.draw_string(bold, Vector2(x + 130 * k, y + 104 * k), cooler_line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.cooler), cooler_col)
	# --- Fish log cells, top right ---
	var fish_list := []
	for f: Dictionary in FishDb.all():
		if f.kind == "fish":
			fish_list.append(f)
	var cell := 18.0 if fish_list.size() <= 10 else 13.0
	var gap := 6.0 if fish_list.size() <= 10 else 4.0
	var right := size.x - 34.0
	var cx := right - fish_list.size() * (cell + gap)
	var lead_text: String = lead.get("text", "")
	var lead_title := String(lead.get("title", "")).to_upper()
	var lead_width := minf(maxf(bold.get_string_size(lead_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.lead)).x,
			mono.get_string_size(lead_title, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.log)).x), LEAD_MAX_WIDTH * k)
	cx = minf(cx, right - lead_width)
	_plate.draw(readout.get_canvas_item(), Rect2(cx - 18, 16, right - cx + 30, 40 + 32 * k if lead.is_empty() else 142 * k))
	if not lead.is_empty():
		readout.draw_string(mono, Vector2(cx, 16 + 92 * k), lead_title, HORIZONTAL_ALIGNMENT_LEFT, right - cx, UiKit.px(TEXT.log), UiKit.AMBER)
		readout.draw_string(bold, Vector2(cx, 16 + 122 * k), lead_text, HORIZONTAL_ALIGNMENT_LEFT, right - cx, UiKit.px(TEXT.lead), UiKit.BONE)
	readout.draw_string(mono, Vector2(cx, 16 + 28 * k), "FISH LOG  %02d/%02d" % [GameState.species_caught(), GameState.species_total()], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.log), SECONDARY)
	for i in fish_list.size():
		var r := Rect2(cx + i * (cell + gap), 16 + 40 * k + (18.0 - cell) * 0.5, cell, cell)
		if GameState.caught.has(fish_list[i].id):
			var c: Array = fish_list[i].color
			readout.draw_rect(r, Color(c[0], c[1], c[2]))
			readout.draw_rect(Rect2(r.get_center() - Vector2(2, 2), Vector2(4, 4)), UiKit.INK)  # Caught reads without the colour
		else:
			readout.draw_rect(r, UiKit.FAINT, false, 2.0)

func _draw_toast_and_place(mono: Font, bold: Font) -> void:
	var k := UiKit.text_scale
	# --- Toast: a comms strip that drops in from the top ---
	if toast_showing():
		var t_in := clampf(_toast_t / 0.2, 0.0, 1.0)
		var t_out := clampf((_toast_len + 0.3 - _toast_t) / 0.3, 0.0, 1.0)
		var a := minf(t_in, t_out)
		var widest := 0.0
		for line in _toast_lines:
			widest = maxf(widest, _toast_text_size(line))
		var tw := minf(widest + 60, size.x - 120)
		var th := 62.0 * k + TOAST_LINE_HEIGHT * k * maxi(0, _toast_lines.size() - 1)
		var tx := (size.x - tw) / 2.0
		var ty := lerpf(110, 150, ease(t_in, 0.4)) * k
		_overlay.draw_rect(Rect2(tx, ty, tw, th), Color(0.02, 0.02, 0.04, 0.9 * a))
		_overlay.draw_rect(Rect2(tx, ty, 6, th), Color(UiKit.AMBER, a))
		_overlay.draw_rect(Rect2(tx, ty + th - 1, tw * clampf(1.0 - _toast_t / _toast_len, 0, 1), 1), Color(UiKit.AMBER, 0.6 * a))
		_overlay.draw_string(mono, Vector2(tx + 22, ty + 23 * k), "COMMS", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.comms), Color(UiKit.AMBER, a))
		for i in _toast_lines.size():
			_overlay.draw_string(bold, Vector2(tx + 22, ty + (51 + TOAST_LINE_HEIGHT * i) * k), _toast_lines[i], HORIZONTAL_ALIGNMENT_LEFT, tw - 40, UiKit.px(TOAST_FONT_SIZE), Color(UiKit.BONE, a))
	# --- Place card, bottom left, when you arrive somewhere ---
	if place_showing():
		var a := clampf(_place_t / 0.25, 0, 1) * clampf((PLACE_SECONDS - _place_t) / 0.5, 0, 1)
		var slide := (1.0 - ease(clampf(_place_t / 0.35, 0, 1), 0.3)) * -40.0
		var py := size.y - 106 - 84 * k
		_overlay.draw_rect(Rect2(34 + slide, py, 60, 4), Color(UiKit.RED, a))
		_overlay.draw_string(UiKit.DISPLAY_FONT, Vector2(34 + slide, py + 52 * k), place_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.place), Color(UiKit.BONE, a))
		_overlay.draw_string(UiKit.DISPLAY_FONT, Vector2(36 + slide, py + 84 * k), place_kana, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.place_kana), Color(UiKit.RED, a))

