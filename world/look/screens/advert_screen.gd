class_name AdvertScreen
extends MeshInstance3D
# A screen showing two adverts in turn (advert_screen.gdshader). Every screen shares one material; the advert
# and its colours are per-instance, so a wall of them costs a draw call each and no more.

const SEEN_FROM := 80.0
static var _material: ShaderMaterial
static var _far_material: ShaderMaterial  # Out of the scene's fog, like the skyline it hangs on

var advert_seed := 0

## level dims it: a dying cabinet, a backlit board
static func make(size: Vector2, seed: int, a: Color, b: Color, level := 1.0, far := false) -> AdvertScreen:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://world/look/screens/advert_screen.gdshader")
		_far_material = ShaderMaterial.new()
		_far_material.shader = Shader.new()
		_far_material.shader.code = _material.shader.code.replace("render_mode unshaded,", "render_mode unshaded, fog_disabled,")
	var screen := AdvertScreen.new()
	var quad := QuadMesh.new()
	quad.size = size
	screen.mesh = quad
	screen.material_override = _far_material if far else _material
	screen.advert_seed = seed
	screen.set_instance_shader_parameter(&"seed", float(seed))
	screen.set_instance_shader_parameter(&"tint_a", a)
	screen.set_instance_shader_parameter(&"tint_b", b)
	screen.set_instance_shader_parameter(&"level", level)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.visibility_range_end = 0.0 if far else SEEN_FROM
	return screen
