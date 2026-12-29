class_name TitleScreen
extends Control
# The title, laid out like a film poster: the name huge and red down the left, its kana running vertically
# beside it, a numbered menu, and a news ticker crawling along the bottom. Opens on PRESS A.

signal chosen(id: String)

const TICKER := "SALTLIGHT WARD  //  RAIN 98%  //  TIDE +2.4 M  //  SLUICE 7 SEALED  //  UPPER HALCYON SUN LAMPS AT 104%  //  NOODLES AT RUI'S UNTIL LATE  //  LOST: ONE CAT, ANSWERS TO 'BYTE'  //  CURFEW LIFTED SECTOR 7  //  "

var options: Array = []  # [{id, text}]
var note := ""  # A line under the menu, such as why there's no Continue
var selected := 0
var pressed_start := false
var _time := 0.0
var _ticker_x := 0.0
var effects := GameSettings.EFFECTS_FULL

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func open(p_options: Array) -> void:
	options = p_options
	selected = 0
	pressed_start = false
	visible = true

func move(step: int) -> void:
	if not pressed_start:
		return
	selected = wrapi(selected + step, 0, options.size())
	Audio.play_cue("ui_move")

func press() -> void:
	if not pressed_start:
		pressed_start = true
		Audio.play_cue("ui_select")
		return
	Audio.play_cue("ui_select")
	chosen.emit(options[selected].id)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if ticker_moves(effects):
		_ticker_x -= delta * 70.0
	queue_redraw()

static func logo_jitter(time: float, level: int) -> float:
	if level != GameSettings.EFFECTS_FULL or fmod(time, 4.3) >= 0.12:
		return 0.0
	return sin(time * 90.0) * 6.0

static func ticker_moves(level: int) -> bool:
	return level != GameSettings.EFFECTS_OFF

func _draw() -> void:
	var s := size
	var display := UiKit.DISPLAY_FONT
	# A dark wash down the left third so the type sits on shadow, not on neon
	var wash := PackedVector2Array([Vector2(0, 0), Vector2(s.x * 0.62, 0), Vector2(s.x * 0.42, s.y), Vector2(0, s.y)])
	draw_colored_polygon(wash, Color(0.0, 0.0, 0.02, 0.55))
	var left := 70.0
	var top := s.y * 0.13
	# The name: two stacked words, with a red/teal split that twitches now and then
	var big := int(clampf(s.y * 0.17, 90, 190))
	var jitter := logo_jitter(_time, effects)
	for word_i in 2:
		var word: String = ["STATIC", "TIDE"][word_i]
		var pos := Vector2(left, top + big * (0.9 + word_i * 0.98))
		draw_string(display, pos + Vector2(-3 - jitter, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(UiKit.TEAL, 0.55))
		draw_string(display, pos + Vector2(3 + jitter, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(UiKit.PINK, 0.45))
		draw_string(display, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, UiKit.RED)
	var name_w := display.get_string_size("STATIC", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	# Kana, one glyph under another, beside the name
	var kana := "スタティック・タイド"
	var ks := int(big * 0.2)
	for i in kana.length():
		draw_string(display, Vector2(left + name_w + 26, top + ks * 1.2 + i * ks * 1.12), kana[i], HORIZONTAL_ALIGNMENT_LEFT, -1, ks, UiKit.BONE)
	# A rule and a credit line under the name
	var rule_y := top + big * 2.15
	draw_rect(Rect2(left, rule_y, name_w * 0.55, 6), UiKit.RED)
	draw_rect(Rect2(left + name_w * 0.55 + 10, rule_y, 40, 6), UiKit.BONE)
	draw_string(UiKit.MONO_FONT, Vector2(left, rule_y + 40), "SALVAGE NIGHTS IN THE SALTLIGHT WARD  //  塩光区", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.BONE)
	var menu_y := rule_y + 100
	if not pressed_start:
		var blink := 0.35 + 0.65 * absf(sin(_time * 2.2))
		var col := Color(UiKit.BONE, blink)
		var glyph_end := _draw_act_glyph(left - 1, menu_y + 6, col)
		draw_string(UiKit.BOLD_FONT, Vector2(glyph_end + 14, menu_y + 16), "PRESS TO BEGIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
	else:
		for i in options.size():
			var y := menu_y + i * 52
			var is_sel := i == selected
			var text: String = options[i].text.to_upper()
			if is_sel:
				var w := UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
				var slide := minf(1.0, fmod(_time * 6.0, 100.0))
				draw_rect(Rect2(left - 12, y - 18, (w + 110) * slide, 46), UiKit.RED)
				draw_string(UiKit.MONO_FONT, Vector2(left, y + 14), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.INK)
				draw_string(UiKit.BOLD_FONT, Vector2(left + 52, y + 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiKit.INK)
			else:
				draw_string(UiKit.MONO_FONT, Vector2(left, y + 14), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.FAINT)
				draw_string(UiKit.BOLD_FONT, Vector2(left + 52, y + 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UiKit.BONE)
		if note != "":
			draw_multiline_string(UiKit.BODY_FONT, Vector2(left, menu_y + options.size() * 52 + 30), note,
				HORIZONTAL_ALIGNMENT_LEFT, s.x * 0.45, 20, -1, UiKit.AMBER)
	# Top right: a station ident and the time
	var stamp := "%s  //  CH.07" % Time.get_time_string_from_system().substr(0, 5)
	var sw := UiKit.MONO_FONT.get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_rect(Rect2(s.x - sw - 76, 26, sw + 48, 36), Color(0.0, 0.0, 0.02, 0.7))
	draw_string(UiKit.MONO_FONT, Vector2(s.x - sw - 40, 50), stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.BONE)
	if fmod(_time, 1.6) < 0.8:
		draw_circle(Vector2(s.x - sw - 58, 44), 6, UiKit.RED)
	# Bottom: the ticker on a black band with a red edge
	var band := Rect2(0, s.y - 46, s.x, 46)
	draw_rect(band, Color(0, 0, 0, 0.8))
	draw_rect(Rect2(0, band.position.y, s.x, 2), UiKit.RED)
	var tw := UiKit.MONO_FONT.get_string_size(TICKER, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var tx := fposmod(_ticker_x, tw)
	for k in 3:
		var x := 170 + tx - tw + k * tw
		draw_string(UiKit.MONO_FONT, Vector2(x, band.position.y + 31), TICKER, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.AMBER)
	draw_rect(Rect2(0, band.position.y, 150, band.size.y), UiKit.RED)
	draw_string(UiKit.BOLD_FONT, Vector2(18, band.position.y + 32), "WARD NEWS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiKit.INK)
	draw_rect(Rect2(150, band.position.y, 20, band.size.y), Color(0, 0, 0, 1))

static func act_glyph() -> Dictionary:
	return PromptBar.glyph_for_button("A")

# The act button as the player's device shows it, its left edge at x. Returns the glyph's right edge, so the
# words after it start clear of a wide keycap.
func _draw_act_glyph(x: float, center_y: float, color: Color) -> float:
	var glyph := act_glyph()
	if glyph.kind == "pad_icon":
		var drawn := PromptBar.PAD_ICON_DRAWN_SIZE * 1.1
		draw_texture_rect(glyph.icon, Rect2(Vector2(x, center_y - drawn / 2.0), Vector2.ONE * drawn), false, color)
		return x + drawn
	var width := UiKit.keycap_width(glyph.text, 17.0)
	UiKit.draw_keycap(self, Vector2(x + width / 2.0, center_y), glyph.text, 17.0, color)
	return x + width
