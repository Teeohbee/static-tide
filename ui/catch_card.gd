class_name CatchCard
extends PanelContainer
# The card that pops up when something comes out of the water.

var name_label: Label
var tag_label: Label
var detail_label: Label
var desc_label: Label
var swatch: ColorRect

func _init() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(640, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	tag_label = UiKit.label("", 22, UiKit.PINK)
	box.add_child(tag_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	swatch = ColorRect.new()
	swatch.custom_minimum_size = Vector2(54, 54)
	row.add_child(swatch)
	name_label = UiKit.label("", 40)
	row.add_child(name_label)
	detail_label = UiKit.label("", 24, UiKit.CYAN)
	box.add_child(detail_label)
	desc_label = UiKit.label("", 24, UiKit.TEXT)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size = Vector2(590, 0)
	box.add_child(desc_label)
	box.add_child(UiKit.label("(A) Keep fishing", 18, UiKit.DIM))
	visible = false

func show_catch(fish: Dictionary, weight: float, is_new: bool) -> void:
	var c: Array = fish.color
	var color := Color(c[0], c[1], c[2])
	swatch.color = color
	name_label.text = fish.name
	var is_data: bool = fish.kind == "data"
	if is_data:
		tag_label.text = "DATA RECOVERED"
		detail_label.text = "Take it to Hex at the Storm Drain to decode."
	elif fish.value == 0:
		tag_label.text = "NEW!" if is_new else ""
		detail_label.text = "%.2f kg    You let it swim away." % weight
	else:
		tag_label.text = "NEW!" if is_new else ""
		detail_label.text = "%.2f kg    Worth %d cr to Rui" % [weight, FishDb.price(fish, weight)]
	desc_label.text = fish.desc
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.GREEN if is_data else color))
	visible = true
