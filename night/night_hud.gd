class_name NightHud
extends CanvasLayer
# What's on screen out hauling: the hold, the buttons, a line of advice and what came up

const SAYS_FOR := 3.2  # Seconds at least

var prompts := PromptBar.new()
var advice := UiKit.outline(UiKit.bold(""))
var hold := UiKit.outline(UiKit.mono("", 30, Color.WHITE))
var card := PanelContainer.new()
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
	card.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.AMBER, 0.93))
	card.visible = false
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 70)
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	apply_text_size()

func apply_text_size() -> void:
	advice.add_theme_font_size_override("font_size", UiKit.px(26))
	hold.add_theme_font_size_override("font_size", UiKit.px(30))

func _process(delta: float) -> void:
	_said_for -= delta
	if _said_for <= 0.0 and advice.text != _hint:
		advice.text = _hint

# Stays until something else is said over it
func hint(text: String) -> void:
	_hint = text

func say(text: String) -> void:
	advice.text = text
	_said_for = stays_for(text)

static func stays_for(text: String) -> float:
	return maxf(SAYS_FOR, UiKit.seconds_to_read(text))

func quiet() -> void:
	_said_for = 0.0

func clear() -> void:
	card.visible = false

func show_hold(night: HaulNight) -> void:
	hold.text = "HOLD %d/%d" % [night.results.size(), night.hold]
	hold.modulate = UiKit.AMBER if night.is_full() else UiKit.BONE

func show_card(thing: SalvageThing, result: Dictionary) -> void:
	var whole: bool = result.condition > 0.99
	var lines := _fresh(card, 430)
	lines.add_child(UiKit.display(thing.name, UiKit.px(34)))
	var note := UiKit.label(thing.note, UiKit.px(26), UiKit.BONE.darkened(0.2))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(note)
	if thing.treasure != "":
		lines.add_child(UiKit.mono("SOMEBODY'S MISSING THIS" if Treasures.record(thing.treasure).kind == Treasures.ITEM else "HEX COULD MEND THIS", UiKit.px(26), UiKit.AMBER))
		card.visible = true
		return
	lines.add_child(UiKit.mono("%d CR" % result.fetched, UiKit.px(44), UiKit.AMBER))
	lines.add_child(UiKit.mono("NOT A SCRATCH" if whole else "%d%% INTACT, OF %d CR" % [roundi(result.condition * 100.0), result.worth], UiKit.px(24), UiKit.BONE))
	card.visible = true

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
