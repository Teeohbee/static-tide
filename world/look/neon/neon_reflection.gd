class_name NeonReflection
extends MeshInstance3D
# A neon sign's smear on the canal: a strip on the water at the nearest point to the sign, turned in the shader to
# run toward the camera. Additive and unshaded; it fades out with distance like the signs' lights.

const REACH := 8.0  # Signs further than this from open water have no reflection
const WATER_Y := 0.02
const HIGHEST_SIGN := 10.0
const WIDTH := 2.0  # Room for the glints to scatter; the streak itself is about a third of it
const LENGTH := 6.0
const SHADER := preload("res://world/look/neon/neon_reflection.gdshader")

var _material: ShaderMaterial

# Where a sign at `at` would reflect: the nearest open water within REACH, or null
static func water_spot(at: Vector3) -> Variant:
	var flat := Vector2(at.x, at.z)
	var best: Variant = null
	var best_distance := REACH
	for rect: Rect2 in WardBuilder.WATER_RECTS:
		var water := rect.grow(-0.3)
		var nearest := Vector2(clampf(flat.x, water.position.x, water.end.x), clampf(flat.y, water.position.y, water.end.y))
		var distance := flat.distance_to(nearest)
		if distance <= best_distance:
			best_distance = distance
			best = Vector3(nearest.x, WATER_Y, nearest.y)
	return best

# Only the big signs, the ones that light the street, low enough on a facade to own a patch of canal
static func worth_reflecting(sign: NeonSign) -> bool:
	return sign.cast_light and sign.global_position.y < HIGHEST_SIGN

func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDTH, LENGTH)
	plane.center_offset = Vector3(0, 0, LENGTH * 0.5)
	mesh = plane
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("size", Vector2(WIDTH, LENGTH))
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	visibility_range_end = 40.0
	visibility_range_end_margin = 10.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	custom_aabb = AABB(Vector3(-LENGTH, -0.1, -LENGTH), Vector3(LENGTH * 2.0, 0.2, LENGTH * 2.0))

func set_tint(color: Color) -> void:
	_material.set_shader_parameter("tint", color)

func tint() -> Color:
	return _material.get_shader_parameter("tint")

func set_energy(value: float) -> void:
	visible = value > 0.001
	_material.set_shader_parameter("energy", value)

func energy() -> float:
	return _material.get_shader_parameter("energy")
