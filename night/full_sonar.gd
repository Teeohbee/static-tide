class_name FullSonar
extends CanvasLayer
# The console's screen and dials filling the player's, for when the deck view is too small to steer by

const SHOWS := Rect2(24, 12, 952, 714)
const DIAL := 230.0
const BRIGHT := 1.2  # The deck's glass glows and this has none

func _init() -> void:
	layer = 0
	visible = false

func show_these(sonar: Control, dials: Array[GaugeFace]) -> void:
	var dark := ColorRect.new()
	dark.color = SonarFace.DARK.darkened(0.55)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var page := Control.new()
	page.custom_minimum_size = Vector2(1280, 800)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	add_child(page)
	page.add_child(_picture(sonar, SHOWS))
	for i in dials.size():
		page.add_child(_picture(dials[i], Rect2(1012, 90 + i * 280, DIAL, DIAL)))

func _picture(panel: Control, at: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = panel.get_viewport().get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = at.position
	picture.size = at.size
	picture.self_modulate = Color(BRIGHT, BRIGHT, BRIGHT)
	return picture
