class_name NightHud
extends CanvasLayer
# What's on screen out hauling: the hold, the buttons, a line of advice, what came up and what the night made

const SAYS_FOR := 3.2  # Seconds

var prompts := PromptBar.new()
var advice := UiKit.outline(UiKit.bold("", UiKit.px(26)))
var hold := UiKit.outline(UiKit.mono("", UiKit.px(30), Color.WHITE))
var card := PanelContainer.new()
var tally := PanelContainer.new()
var _said_for := 0.0
var _hint := ""

func _ready() -> void:
	prompts.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompts.offset_top = -62
	prompts.offset_bottom = -18
	add_child(prompts)
	advice.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	advice.offset_top = -108
	advice.offset_bottom = -66
	advice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(advice)
	hold.position = Vector2(40, 32)
	add_child(hold)
	for panel: PanelContainer in [card, tally]:
		panel.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.AMBER, 0.93))
		panel.visible = false
		add_child(panel)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 70)
	tally.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for panel: PanelContainer in [card, tally]:
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	tally.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _process(delta: float) -> void:
	_said_for -= delta
	if _said_for <= 0.0 and advice.text != _hint:
		advice.text = _hint

# Stays until something else is said over it
func hint(text: String) -> void:
	_hint = text

func say(text: String) -> void:
	advice.text = text
	_said_for = SAYS_FOR

func quiet() -> void:
	_said_for = 0.0

func clear() -> void:
	card.visible = false
	tally.visible = false

func show_hold(night: HaulNight) -> void:
	hold.text = "HOLD %d/%d" % [night.results.size(), HaulNight.HOLD]
	hold.modulate = UiKit.AMBER if night.is_full() else UiKit.BONE

func show_card(thing: SalvageThing, result: Dictionary) -> void:
	var whole: bool = result.condition > 0.99
	var lines := _fresh(card, 430)
	lines.add_child(UiKit.display(thing.name, UiKit.px(34)))
	var note := UiKit.label(thing.note, UiKit.px(26), UiKit.BONE.darkened(0.2))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(note)
	lines.add_child(UiKit.mono("%d CR" % result.fetched, UiKit.px(44), UiKit.AMBER))
	lines.add_child(UiKit.mono("NOT A SCRATCH" if whole else "%d%% INTACT, OF %d CR" % [roundi(result.condition * 100.0), result.worth], UiKit.px(24), UiKit.BONE))
	card.visible = true

func show_night(night: HaulNight) -> void:
	var lines := _fresh(tally, 760)
	lines.add_child(UiKit.display("Home" if not night.results.is_empty() else "Home, with nothing", UiKit.px(44)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 6)
	lines.add_child(grid)
	for result in night.results:
		var first := UiKit.label(result.name, UiKit.px(28))
		first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(first)
		for cell: Array in [["%d%%" % roundi(result.condition * 100.0), UiKit.BONE], ["%d CR" % result.fetched, UiKit.AMBER]]:
			var number := UiKit.mono(cell[0], UiKit.px(26), cell[1])
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(number)
	lines.add_child(UiKit.mono("%d CR" % night.total(), UiKit.px(48), UiKit.AMBER))
	tally.visible = true

func _fresh(panel: PanelContainer, wide: float) -> VBoxContainer:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	panel.custom_minimum_size = Vector2(wide * UiKit.text_scale, 0)
	panel.size = Vector2.ZERO
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	panel.add_child(lines)
	return lines
