class_name Hud
extends Control
# Always on screen while roaming: the clock, credits, the cooler, log progress, the button prompt, and toasts.

var clock_label: Label
var credits_label: Label
var log_label: Label
var prompt_label: Label
var toast_label: Label
var _toast_left := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var top := PanelContainer.new()
	top.position = Vector2(24, 20)
	add_child(top)
	var rows := VBoxContainer.new()
	top.add_child(rows)
	clock_label = UiKit.label("", 26, UiKit.CYAN)
	credits_label = UiKit.label("", 22)
	log_label = UiKit.label("", 20, UiKit.DIM)
	rows.add_child(clock_label)
	rows.add_child(credits_label)
	rows.add_child(log_label)
	prompt_label = UiKit.label("", 24)
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.position.y = -60
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	prompt_label.add_theme_constant_override("outline_size", 8)
	add_child(prompt_label)
	toast_label = UiKit.label("", 28, UiKit.AMBER)
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.position.y = 40
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	toast_label.add_theme_constant_override("outline_size", 10)
	add_child(toast_label)

func _process(delta: float) -> void:
	clock_label.text = GameState.clock_text() + ("  night" if GameState.is_night() else "  day")
	var cooler := GameState.cooler.size()
	credits_label.text = "%d cr    Cooler: %d fish" % [GameState.credits, cooler]
	log_label.text = "Fish log %d / %d" % [GameState.species_caught(), GameState.species_total()]
	if _toast_left > 0.0:
		_toast_left -= delta
		toast_label.modulate.a = clampf(_toast_left, 0.0, 1.0)

func set_prompt(text: String) -> void:
	prompt_label.text = text

func toast(text: String, seconds := 3.5) -> void:
	toast_label.text = text
	_toast_left = seconds
	toast_label.modulate.a = 1.0
