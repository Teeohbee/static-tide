class_name WardPainter
extends Node
# Puts whatever joins the ward under its light: characters, fish and props keep their meshes and colours, and are drawn
# with ward_thing.gdshader. See-through things are left alone; lights are put out, since the ward's are its own.

const FIGURE := "res://world/shaders/figure.gdshader"
const CLOTH := "res://assets/harbour_cast/harbour_fabric.gdshader"
const GLOW := "res://world/look/props/glow_vcol.gdshader"
const FULLY_LIT := 1.5  # A glowing material's energy, from which it shines flat out

var look: WardLook
var _made := {}  # Source material -> ward material
var _live: Array[Array] = []  # [source, made]: glowing materials the game turns up and down

func _init(ward_look: WardLook) -> void:
	look = ward_look
	name = "Painter"
	process_priority = 90

func paint_all(root: Node) -> void:
	for node in root.find_children("*", "Node3D", true, false):
		paint(node)
	if root is Node3D:
		paint(root)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if node is VisualInstance3D and not node is WardPiece:
		_paint_later.call_deferred(node.get_instance_id())

func _paint_later(id: int) -> void:
	var node := instance_from_id(id) as Node
	if node != null and not node.is_queued_for_deletion():
		paint(node)

func paint(node: Node) -> void:
	if node is Light3D:
		(node as Light3D).visible = false
		return
	var piece := node as MeshInstance3D
	if piece == null or piece is WardPiece or piece.mesh == null:
		return
	if piece.material_override != null:
		piece.material_override = painted(piece.material_override)
		return
	for i in piece.mesh.get_surface_count():
		var source := piece.get_active_material(i)
		var made := painted(source)
		if made != source:
			piece.set_surface_override_material(i, made)

func painted(source: Material) -> Material:
	if _made.has(source):
		return _made[source]
	var made := _make(source)
	if made != null:
		_made[source] = made
		look.dress(made)
	return made if made != null else source

func _make(source: Material) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = WardLook.THING
	if source is ShaderMaterial and (source as ShaderMaterial).shader != null:
		match (source as ShaderMaterial).shader.resource_path:
			FIGURE:
				made.set_shader_parameter(&"a_person", (source as ShaderMaterial).get_shader_parameter(&"planed") != false)
				return made
			GLOW:
				made.set_shader_parameter(&"shining", 1.0)
				return made
			CLOTH:
				made.shader = WardLook.CLOTH
				for setting: StringName in [&"fabric", &"glow", &"dye", &"carried"]:
					made.set_shader_parameter(setting, (source as ShaderMaterial).get_shader_parameter(setting))
				return made
		return null
	var plain := source as StandardMaterial3D
	if plain == null or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or plain.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
		return null
	made.set_shader_parameter(&"painted", plain.vertex_color_use_as_albedo)
	var colour := plain.emission if plain.emission_enabled else plain.albedo_color
	made.set_shader_parameter(&"tint", Vector3(colour.r, colour.g, colour.b))
	if plain.emission_enabled:
		_live.append([plain, made, -1.0])
	return made

func _process(_delta: float) -> void:
	for pair in _live:
		var energy: float = (pair[0] as StandardMaterial3D).emission_energy_multiplier
		if energy != pair[2]:
			pair[2] = energy
			(pair[1] as ShaderMaterial).set_shader_parameter(&"shining", clampf(energy / FULLY_LIT, 0.0, 1.0))
