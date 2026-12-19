class_name HintCard
extends PanelContainer
# A first-time hint (Onboarding) as its own card: who's calling with their portrait, a title, the hint with its
# buttons drawn for the device in hand, and A to put it away. The ward holds the world still while it's up (Ward.Mode.HINT).

var title_label: Label
var from_label: Label
var portrait: Control
var portrait_id := ""
var _time := 0.0
var body_label: Label
var prompts: PromptBar
var moment := ""
var _enter := 1.0

func _init() -> void:
	theme = UiKit.theme()
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.AMBER, 0.95))
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -120
	custom_minimum_size = Vector2(810, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	portrait = Control.new()
	portrait.custom_minimum_size = Vector2(110, 125)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.draw.connect(_draw_portrait)
	row.add_child(portrait)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	row.add_child(box)
	from_label = UiKit.mono("FIRST TIME", 20, UiKit.DIM)
	box.add_child(from_label)
	title_label = UiKit.display("", 32, UiKit.AMBER)
	box.add_child(title_label)
	body_label = UiKit.label("", 26, UiKit.BONE, UiKit.BODY_FONT)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(620, 0)
	box.add_child(body_label)
	prompts = PromptBar.new()
	prompts.align = HORIZONTAL_ALIGNMENT_LEFT
	prompts.font_size = 20
	prompts.set_prompts([["A", "Got it"]])
	box.add_child(prompts)
	visible = false

func _enter_tree() -> void:
	if not InputGlyphs.device_changed.is_connected(_on_device_changed):
		InputGlyphs.device_changed.connect(_on_device_changed)

func _exit_tree() -> void:
	if InputGlyphs.device_changed.is_connected(_on_device_changed):
		InputGlyphs.device_changed.disconnect(_on_device_changed)

func _on_device_changed(_mode: int) -> void:
	if visible:
		_fill()

func show_hint(p_moment: String) -> void:
	moment = p_moment
	_fill()
	visible = true
	_enter = 0.0
	modulate.a = 0.0
	Audio.play_cue("ui_select")

func _fill() -> void:
	var who: String = Onboarding.SPEAKERS.get(moment, "")
	portrait_id = UiKit.portrait_for(who)
	portrait.visible = portrait_id != ""
	from_label.text = "%s  //  ON THE RADIO" % who.to_upper() if who != "" else "FIRST TIME"
	portrait.queue_redraw()
	title_label.text = String(Onboarding.TITLES.get(moment, "")).to_upper()
	body_label.text = Onboarding.resolve(Onboarding.HINTS.get(moment, ""), InputGlyphs.mode)

func dismiss() -> void:
	visible = false
	Audio.play_cue("ui_move")

func _draw_portrait() -> void:
	if portrait_id == "":
		return
	var r := Rect2(Vector2.ZERO, portrait.size)
	portrait.draw_rect(r, Color(UiKit.AMBER, 0.1))
	PortraitKit.draw(portrait, PortraitKit.commands(portrait_id, PortraitKit.Look.FILM, UiKit.AMBER, r, _time, _enter < 1.0))
	portrait.draw_rect(r, UiKit.AMBER, false, 2.0)

func _process(delta: float) -> void:
	if visible and portrait_id != "":
		_time += delta
		portrait.queue_redraw()
	if visible and _enter < 1.0:
		_enter = minf(_enter + delta * 6.0, 1.0)
		modulate.a = _enter
