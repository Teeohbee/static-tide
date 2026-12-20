class_name DialogueBox
extends PanelContainer
# A lower third: the speaker's portrait (PortraitKit's film look) or their mark, and a voice meter on the left, their name and kana above the line, the line
# typing out with soft voice blips. TIDEWARDEN's logs read like a terminal. Act finishes typing, then moves on.

signal finished
signal line_started(line: Dictionary)
signal voiced(who: String)

var chars_per_second := 52.0

var lines: Array = []
var index := 0
var speaker_label: Label
var kana_label: Label
var text_label: Label
var hint_label: Label
var portrait: Control
var _shown := 0.0
var _speaker := {}
var portrait_id := ""  # The current speaker's PortraitKit face, or "" to draw their mark
var _blip_left := 0.0
var _time := 0.0
var _enter := 1.0

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -560
	offset_right = 560
	offset_top = -262
	offset_bottom = -46
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	add_child(row)
	portrait = Control.new()
	portrait.custom_minimum_size = Vector2(132, 150)
	portrait.draw.connect(_draw_portrait)
	row.add_child(portrait)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 16)
	box.add_child(name_row)
	speaker_label = UiKit.display("", 30, UiKit.AMBER)
	kana_label = UiKit.label("", 18, UiKit.DIM, UiKit.DISPLAY_FONT)
	kana_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(speaker_label)
	name_row.add_child(kana_label)
	text_label = UiKit.label("", 30)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(880, 104)
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(text_label)
	hint_label = UiKit.mono("", 18, UiKit.DIM)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint_label)
	visible = false

func apply_text_size() -> void:
	speaker_label.add_theme_font_size_override("font_size", UiKit.px(30))
	kana_label.add_theme_font_size_override("font_size", UiKit.px(18))
	text_label.add_theme_font_size_override("font_size", UiKit.px(30))
	text_label.custom_minimum_size = Vector2(880, 104 * UiKit.text_scale)
	hint_label.add_theme_font_size_override("font_size", UiKit.px(18))

func play(p_lines: Array) -> void:
	apply_text_size()
	lines = p_lines
	index = 0
	visible = true
	_enter = 0.0
	_show_line()

func _show_line() -> void:
	var line: Dictionary = lines[index]
	_speaker = UiKit.SPEAKERS.get(line.who, {"color": UiKit.BONE, "kana": "", "pitch": 600.0, "mark": line.who.left(1)})
	var color: Color = _speaker.color
	portrait_id = UiKit.portrait_for(line.who)
	speaker_label.text = line.who.to_upper()
	speaker_label.add_theme_color_override("font_color", color)
	kana_label.text = _speaker.kana
	add_theme_stylebox_override("panel", UiKit.panel_style(color, 0.92))
	var is_log: bool = line.who == "TIDEWARDEN"
	text_label.text = ("> " + line.text) if is_log else line.text
	text_label.add_theme_font_override("font", UiKit.MONO_FONT if is_log else UiKit.BODY_FONT)
	text_label.add_theme_font_size_override("font_size", UiKit.px(26 if is_log else 30))
	text_label.add_theme_color_override("font_color", UiKit.TEAL if is_log else UiKit.BONE)
	text_label.visible_characters = 0
	_shown = 0.0
	hint_label.text = "%d / %d" % [index + 1, lines.size()]
	line_started.emit(line)

func is_typing() -> bool:
	return text_label.visible_characters >= 0 and text_label.visible_characters < text_label.text.length()

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_enter = minf(_enter + delta * 5.0, 1.0)
	modulate.a = _enter
	if is_typing():
		_shown = INF if is_inf(chars_per_second) else _shown + delta * chars_per_second
		var before := text_label.visible_characters
		text_label.visible_characters = -1 if is_inf(_shown) else int(_shown)
		_blip_left -= delta
		if text_label.visible_characters != before and _blip_left <= 0.0:
			var ch := text_label.text.substr(maxi(text_label.visible_characters - 1, 0), 1)
			if ch.strip_edges() != "":
				Audio.play_voice(_speaker.get("pitch", 600.0))
				voiced.emit(String(lines[index].who))
				_blip_left = 0.07
		if text_label.visible_characters >= text_label.text.length():
			text_label.visible_characters = -1
	portrait.queue_redraw()
	if not is_typing():
		hint_label.text = "%d / %d    %s" % [index + 1, lines.size(), "▼" if fmod(_time, 0.8) < 0.5 else " "]

func _draw_portrait() -> void:
	var s := portrait.size
	var color: Color = _speaker.get("color", UiKit.BONE)
	var r := Rect2(0, 0, s.x, s.x)
	portrait.draw_rect(r, Color(color.r, color.g, color.b, 0.1))
	if portrait_id != "":
		PortraitKit.draw(portrait, PortraitKit.commands(portrait_id, PortraitKit.Look.FILM, color, r, _time, is_typing()))
	portrait.draw_rect(r, color, false, 2.0)
	# Corner ticks
	for corner: Vector2 in [Vector2(0, 0), Vector2(s.x, 0), Vector2(0, s.x), Vector2(s.x, s.x)]:
		var dx := 12.0 if corner.x == 0 else -12.0
		var dy := 12.0 if corner.y == 0 else -12.0
		portrait.draw_line(corner, corner + Vector2(dx, 0), color, 4.0)
		portrait.draw_line(corner, corner + Vector2(0, dy), color, 4.0)
	if portrait_id == "":
		var mark: String = _speaker.get("mark", "?")
		var fs := 72
		var w := UiKit.DISPLAY_FONT.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		portrait.draw_string(UiKit.DISPLAY_FONT, Vector2((s.x - w) / 2.0, s.x * 0.66), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	# Voice meter: bars that dance while the line is typing
	var bars := 11
	var bw := s.x / bars
	for i in bars:
		var amp := 0.12
		if is_typing():
			amp = 0.2 + 0.8 * absf(sin(_time * (9.0 + i * 1.7) + i * 1.3)) * absf(sin(_time * 3.1 + i))
		var bh := 18.0 * amp
		portrait.draw_rect(Rect2(i * bw + 1, s.y - bh, bw - 3, bh), color)

func advance() -> void:
	if is_typing():
		text_label.visible_characters = -1
		return
	index += 1
	if index >= lines.size():
		visible = false
		finished.emit()
	else:
		Audio.play_cue("ui_move")
		_show_line()
