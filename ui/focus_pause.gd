class_name FocusPause
extends Control
# While the game is away (the Steam overlay, a suspend) the whole tree holds still; coming back, it waits behind
# this card for a fresh press of A or pause, so a fish fight or a haul never carries on without hands on it.

var allowed: Callable = func() -> bool: return true  # The ward says no on the title, which can play on
var holding := false
var _seen_up := false  # The press that resumes must start after the card is up, not be held over from before
var _pressed := false

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.03, 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.TEAL, 0.95))
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var title := UiKit.display("PAUSED", 48, UiKit.BONE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var prompts := PromptBar.new()
	prompts.font_size = 22
	prompts.custom_minimum_size = Vector2(320, 40)
	prompts.set_prompts([["A", "Back to it"]])
	box.add_child(prompts)
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not get_tree().paused and allowed.call():
		hold()

func hold() -> void:
	holding = true
	_seen_up = false
	_pressed = false
	visible = true
	get_tree().paused = true

func _process(_delta: float) -> void:
	if not holding:
		return
	var down := Input.is_action_pressed("act") or Input.is_action_pressed("pause")
	if not _seen_up:
		_seen_up = not down
	elif down:
		_pressed = true
	elif _pressed:
		_resume()

# On the release, so the press that resumes isn't also seen by the mode underneath
func _resume() -> void:
	holding = false
	visible = false
	get_tree().paused = false
