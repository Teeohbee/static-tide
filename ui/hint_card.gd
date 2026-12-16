class_name HintCard
extends PanelContainer
# A first-time hint (Onboarding) as its own card: a title, the hint with its buttons drawn for the device in hand,
# and A to put it away. The ward holds the world still while it's up (Ward.Mode.HINT).

var title_label: Label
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
	custom_minimum_size = Vector2(680, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	box.add_child(UiKit.mono("FIRST TIME", 20, UiKit.DIM))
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
	title_label.text = String(Onboarding.TITLES.get(moment, "")).to_upper()
	body_label.text = Onboarding.resolve(Onboarding.HINTS.get(moment, ""), InputGlyphs.mode)

func dismiss() -> void:
	visible = false
	Audio.play_cue("ui_move")

func _process(delta: float) -> void:
	if visible and _enter < 1.0:
		_enter = minf(_enter + delta * 6.0, 1.0)
		modulate.a = _enter
