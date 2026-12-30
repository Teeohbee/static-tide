class_name Hud
extends Control
# On screen at Home: a readout top left (the date, the part of the day, the weather and your money), the button
# prompts along the bottom and comms toasts that slide in.

const TEXT := {
	"date": 20, "part_of_day": 40, "weather": 20, "credits": 28, "comms": 20, "toast": 26,
}
const TOAST_FONT_SIZE: int = TEXT.toast
const PROMPT_FONT_SIZE := 24
const PROMPT_MARGIN := 34.0
const DIM_ALPHA := 0.3  # Under a menu, dialogue or the log: one thing to read at a time
const LEAST_WIDTH := 254.0  # Of the readout, so it doesn't change size with the weather
const DIM_RATE := 4.0
const TOAST_MAX_LINES := 3
const TOAST_LINE_HEIGHT := 30.0
const EXTRA_LINE_SECONDS := 1.5  # Each line past the first holds the toast this much longer, to read it

var prompt_bar: PromptBar
var toast_text := ""
var _toast_lines := PackedStringArray()
var _toast_t := 99.0
var _toast_len := 3.5
var _shown_credits := 0.0
var credits_at_once := false  # Under a shop menu, which shows its own total: no counting up to it
var dimmed := false
var _overlay: Control  # Toasts, over the readout
var readout: Control  # Steps back under menus; toasts don't
# A solid plate behind the readout, so it reads over a bright sign as well as over the dark
var _plate := UiKit.panel_style(UiKit.FAINT, PLATE_ALPHA, 12.0)
const PLATE_ALPHA := 0.78
const SECONDARY := Color(0.93, 0.9, 0.84, 0.7)  # Bone at 70%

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
	readout.draw.connect(func() -> void: _draw_readout(UiKit.MONO_FONT, UiKit.BOLD_FONT))
	add_child(readout)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(func() -> void: _draw_toast(UiKit.MONO_FONT, UiKit.BOLD_FONT))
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

func _process(delta: float) -> void:
	_toast_t += delta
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

func toast_showing() -> bool:
	return _toast_t < _toast_len + 0.3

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

static func date_line(day: int) -> String:
	return "%s  //  DAY %02d" % ["LANTERN NIGHT" if Calendar.is_festival(day) else Calendar.date_text(day).to_upper(), day]

func _draw_readout(mono: Font, bold: Font) -> void:
	var k := UiKit.text_scale
	var x := 34.0
	var y := 30.0
	var date := date_line(GameState.day)
	var w := GameState.weather()
	var weather_text: String = Calendar.WEATHER_NAMES[w].to_upper()
	if Calendar.RAIN[w] > 0.0:
		weather_text += "  %d%%" % roundi(Calendar.RAIN[w] * 100)
	var wide := maxf(maxf(mono.get_string_size(date, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.date)).x,
			160 * k + mono.get_string_size(weather_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.weather)).x), LEAST_WIDTH * k)
	_plate.draw(readout.get_canvas_item(), Rect2(x - 24, y - 14, wide + 46, 152 * k))
	readout.draw_rect(Rect2(x - 14, y - 6, 4, 152 * k - 16), UiKit.RED)
	readout.draw_string(mono, Vector2(x, y + 14 * k), date, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.date), UiKit.AMBER if Calendar.is_festival(GameState.day) else SECONDARY)
	readout.draw_string(bold, Vector2(x, y + 54 * k), part_of_day(GameState.hour), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.part_of_day), UiKit.BONE)
	readout.draw_string(mono, Vector2(x, y + 78 * k), weather_text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.weather), UiKit.TEAL if w == "storm" else SECONDARY)
	readout.draw_string(bold, Vector2(x, y + 106 * k), "%d CR" % shown_credits(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(TEXT.credits), UiKit.AMBER)

func _draw_toast(mono: Font, bold: Font) -> void:
	var k := UiKit.text_scale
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
