class_name BuoyMark
extends Control
# Which way the buoy is once you're homeward, at the edge of the screen while it's out of sight, lit when it flashes

const MARGIN := 34.0
const ARROW := Vector2(16, 22)  # Along and half across, in pixels
const GAP := 14.0

var is_calm := false  # Stays lit between flashes
var way := 0.0  # -1 it's off to the left, 1 to the right, 0 nothing to say
var _name := UiKit.outline(UiKit.mono("BUOY", 26, UiKit.TEAL))

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_name)

func apply_text_size() -> void:
	_name.add_theme_font_size_override("font_size", UiKit.px(26))

func follow(camera: Camera3D, lamp: Vector3, is_heard: bool, is_flashing: bool) -> void:
	way = 0.0
	if is_heard and (is_flashing or is_calm) and not camera.is_position_in_frustum(lamp):
		way = 1.0 if camera.global_basis.x.dot(lamp - camera.global_position) > 0.0 else -1.0
	visible = way != 0.0
	if visible:
		_name.size = _name.get_minimum_size()
		var inset := MARGIN + ARROW.x + GAP
		_name.position = Vector2(size.x - inset - _name.size.x if way > 0.0 else inset, (size.y - _name.size.y) * 0.5)
		queue_redraw()

func _draw() -> void:
	var tip := Vector2(size.x - MARGIN if way > 0.0 else MARGIN, size.y * 0.5)
	var bent := PackedVector2Array([tip + Vector2(-way * ARROW.x, -ARROW.y), tip, tip + Vector2(-way * ARROW.x, ARROW.y)])
	draw_polyline(bent, Color.BLACK, 12.0)
	draw_polyline(bent, UiKit.TEAL, 6.0)
