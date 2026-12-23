class_name WardSparks
extends MeshInstance3D
# Fireworks over the city: every burst on the same beat

const COUNT := 720
const BURST := 120

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var points := PackedVector3Array()
	var extra := PackedColorArray()
	for i in COUNT:
		var y := rng.randf_range(-1.0, 1.0)
		var turn := rng.randf() * TAU
		var out := sqrt(1.0 - y * y)
		points.append(Vector3(out * cos(turn), y, out * sin(turn)))
		@warning_ignore("integer_division")
		extra.append(Color((i / BURST) / 8.0, rng.randf(), rng.randf()))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = extra
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	mesh = made
	material_override = preload("res://world_v2/look/ward_sparks.tres")
	custom_aabb = AABB(Vector3(-90, 60, -300), Vector3(210, 140, 70))
	layers = WardLook.CITY_LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
