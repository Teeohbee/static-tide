@tool
extends EditorScenePostImport
## Runs whenever a Harbour Cast GLB is imported. Swaps in the fabric shader and loops the idle.

const SHADER := preload("res://assets/harbour_cast/harbour_fabric.gdshader")

var _made := {}


func _post_import(scene: Node) -> Object:
	_visit(scene)
	return scene


func _visit(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for i: int in node.mesh.get_surface_count():
			node.mesh.surface_set_material(i, _convert(node.mesh.surface_get_material(i)))
	elif node is AnimationPlayer and node.has_animation("Idle"):
		node.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		node.autoplay = "Idle"
	for child in node.get_children():
		_visit(child)


func _convert(old: Material) -> Material:
	if not old is BaseMaterial3D:
		return old
	var id := old.resource_name
	if id.ends_with("_glass"):
		return old  # the eel tank keeps a see-through standard material
	if _made.has(id):
		return _made[id]
	var mat := ShaderMaterial.new()
	mat.resource_name = id
	mat.shader = SHADER
	if old.albedo_texture:
		mat.set_shader_parameter("fabric", old.albedo_texture)
	if "_glow_" in id:
		mat.set_shader_parameter("glow", old.emission)
	elif id.ends_with("_metal"):
		mat.set_shader_parameter("gloss", 1.0)
	elif id.ends_with("_satin"):
		mat.set_shader_parameter("gloss", 0.5)
	elif id.ends_with("_skin"):
		mat.set_shader_parameter("is_skin", 1.0)
		mat.set_shader_parameter("gloss", 0.12)
	_made[id] = mat
	return mat
