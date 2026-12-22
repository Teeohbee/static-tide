class_name TerminalView
extends Control
# The terminal filling the screen while you use it (docs/spec.md: "inside, the terminal is fullscreen"), with the
# CRT over it. It shows the same picture as the console on the barge. The picture keeps the Deck's 16:10 shape and
# is centred, with black either side on a 16:9 TV. Nothing shows behind it, so the ward isn't drawn while it's up.

const CRT_SHADER := preload("res://terminal/terminal_crt.gdshader")

var crt_material: ShaderMaterial  # Its scan_alpha is the CRT setting

func _init(screen_texture: Texture2D) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	var picture := TextureRect.new()
	picture.texture = screen_texture
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	var crt := ColorRect.new()
	crt.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt_material = ShaderMaterial.new()
	crt_material.shader = CRT_SHADER
	crt.material = crt_material
	add_child(crt)
	visibility_changed.connect(_draw_the_ward_only_when_seen)
	tree_exiting.connect(func() -> void: get_viewport().disable_3d = false)

func _draw_the_ward_only_when_seen() -> void:
	if is_inside_tree():
		get_viewport().disable_3d = visible
