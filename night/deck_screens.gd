class_name DeckScreens
extends Node
# The sonar's screen and its two dials, on the console

var face := SonarFace.new()
var gauges: Array[GaugeFace] = []
var _barge: Barge
var _views: Array[SubViewport] = []

func _init(barge: Barge) -> void:
	_barge = barge

func _ready() -> void:
	_mount(face, SonarFace.SIZE, DeckKit.SCREEN_AT, DeckKit.SCREEN)
	for i in 2:
		var gauge := GaugeFace.new()
		gauge.title = ["LOAD", "INTACT"][i]
		gauge.red = [Vector2(0.75, 1.0), Vector2(0.0, 0.3)][i]
		gauges.append(gauge)
		var glass := _mount(gauge, GaugeFace.SIZE, DeckKit.DIALS[i], Vector2.ONE * DeckKit.DIAL)
		for setting: Array in [[&"bow", 0.0], [&"lines", 0.0], [&"gain", 0.60], [&"is_round", true]]:
			glass.set_shader_parameter(setting[0], setting[1])

func _mount(panel: Control, pixels: Vector2i, at: Vector3, size: Vector2) -> ShaderMaterial:
	var view := SubViewport.new()
	view.size = pixels
	view.disable_3d = true
	view.transparent_bg = true
	panel.size = pixels
	view.add_child(panel)
	add_child(view)
	_views.append(view)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	glass.mesh = quad
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://night/deck_screen.gdshader")
	shine.set_shader_parameter(&"screen_texture", view.get_texture())
	glass.material_override = shine
	glass.transform = DeckKit.console() * Transform3D(Basis.IDENTITY, at)
	_barge.hull.add_child(glass)
	return shine

# Only drawn while somebody's at them; dark when they leave
func power(is_on: bool) -> void:
	if not is_on:
		face.haul = null
		face.ahead = null
		face.queue_redraw()
	for view in _views:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_on else SubViewport.UPDATE_ONCE
		view.process_mode = Node.PROCESS_MODE_INHERIT if is_on else Node.PROCESS_MODE_DISABLED
