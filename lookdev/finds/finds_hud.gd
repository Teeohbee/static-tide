class_name FindsHud
extends CanvasLayer
# The few words on screen: a prompt, what a thing is as it surfaces, and which ideas are switched on

const KINDS := {"salvage": "SALVAGE", "collectable": "FOR THE SHELF", "possession": "SOMEBODY'S", "record": "TO READ AT HOME"}
const WHICH_LASTS := 4.0

var _prompt := UiKit.outline(UiKit.bold("", 26))
var _which := UiKit.outline(UiKit.mono("", 18, UiKit.BONE))
var _strain := ColorRect.new()
var _card := PanelContainer.new()
var _kind := UiKit.mono("", 18, UiKit.AMBER)
var _name := UiKit.display("", 30)
var _line := UiKit.label("", 24)
var _which_left := 0.0

func _ready() -> void:
	for label: Label in [_prompt, _which]:
		add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -92
	_which.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_which.offset_top = 24
	_strain.color = UiKit.AMBER
	_strain.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(_strain)
	_card.theme = UiKit.theme()
	var rows := VBoxContainer.new()
	for row: Label in [_kind, _name, _line]:
		rows.add_child(row)
	_card.add_child(rows)
	add_child(_card)
	_card.position = Vector2(70, 90)
	_card.visible = false

func _process(delta: float) -> void:
	_which_left -= delta
	_which.modulate.a = clampf(_which_left, 0.0, 1.0)

func say_which(text: String) -> void:
	_which.text = text
	_which_left = WHICH_LASTS

func prompt(button: String, text: String) -> void:
	_prompt.text = text if button == "" or text == "" else "( %s )  %s" % [button, text]
	_prompt.modulate = UiKit.AMBER if text == "LET GO" else Color.WHITE

func show_strain(share: float) -> void:
	_strain.visible = share > 0.0
	_strain.size = Vector2(300.0 * share, 6)
	_strain.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 150.0, get_viewport().get_visible_rect().size.y - 104)

func show_find(find: Dictionary, book: FindsBook) -> void:
	_card.visible = not find.is_empty()
	if find.is_empty():
		return
	_kind.text = KINDS[find.kind]
	_name.text = find.name
	var takes := FindsBook.slots(find)
	_line.text = "%s\n%s" % [find.surface, "Takes no room" if takes == 0 else "Takes %d of %d left" % [takes, FindsBook.HOLD - book.used()]]
	_card.reset_size()
