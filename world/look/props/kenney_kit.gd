class_name KenneyKit
## Loads Kenney CC0 models from res://assets/kenney/<kit>/<name>.glb, swaps
## their materials for the wet night shader, and reports their footprint.

const ROOT := "res://assets/kenney/"

static var _mats := {}
static var _aabbs := {}


## Instantiate a model with the night material. `tint` darkens/colours the walls.
static func spawn(kit: String, name: String, tint := Color(0.5, 0.5, 0.5), windows := true) -> Node3D:
	var scene: PackedScene = load("%s%s/%s.glb" % [ROOT, kit, name])
	var n: Node3D = scene.instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = null
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null or src.albedo_texture == null:
				continue
			mi.set_surface_override_material(s, night_material(src.albedo_texture, tint, windows))
	return n


static func night_material(tex: Texture2D, tint: Color, windows := true) -> ShaderMaterial:
	var key := "%s|%s|%s" % [tex.resource_path, tint.to_html(), windows]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://world/look/props/kenney_night.gdshader")
	m.set_shader_parameter("albedo_tex", tex)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("light_windows", windows)
	_mats[key] = m
	return m


## Model-space bounds of a model (cached).
static func bounds(kit: String, name: String) -> AABB:
	var key := kit + "/" + name
	if _aabbs.has(key):
		return _aabbs[key]
	var n: Node3D = (load("%s%s/%s.glb" % [ROOT, kit, name]) as PackedScene).instantiate()
	var ab := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != n:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var a := xf * mi.get_aabb()
		ab = a if first else ab.merge(a)
		first = false
	n.free()
	_aabbs[key] = ab
	return ab
