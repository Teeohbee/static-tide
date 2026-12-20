class_name BargeWake
extends Node3D
# What the barge does to the water under way: a ribbon of churned water trailing the stern (WakeTrail), a V of
# bow wave off the stem, spray off the bow past WakeTrail.SPRAY_FROM, and a ring of ripples round the hull drawn by
# the canal water shader.

const WATER_Y := 0.035
const STERN := 2.5  # Metres aft of the barge's origin
const BOW := -2.2
const BOW_WAVE_LENGTH := 2.4
const BOW_WAVE_SPREAD := 0.45  # Radians each arm of the V opens from the keel line
const FOAM := Color(0.75, 0.9, 1.0)
const WATER_MATERIAL := DistrictKit.LOOKDEV + "water/canal_water.tres"
const FOAM_SHADER := preload("res://world/look/water/wake_foam.gdshader")

var trail := WakeTrail.new()
var _ribbon: ImmediateMesh
var _bow_arms: Array[MeshInstance3D] = []
var _bow_material: StandardMaterial3D
var _spray: CPUParticles3D
var _splash: CPUParticles3D
const SPLASH_FROM := 0.3  # Share of top speed into a wall that throws spray
var _water: ShaderMaterial
var _sent := Vector3.INF

func _ready() -> void:
	_ribbon = ImmediateMesh.new()
	var ribbon := MeshInstance3D.new()
	ribbon.name = "WakeRibbon"
	ribbon.mesh = _ribbon
	ribbon.top_level = true
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := ShaderMaterial.new()
	foam.shader = FOAM_SHADER
	ribbon.material_override = foam
	add_child(ribbon)
	_bow_material = _foam_material()
	for side: float in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.35, BOW_WAVE_LENGTH)
		quad.orientation = PlaneMesh.FACE_Y
		arm.mesh = quad
		arm.material_override = _bow_material
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.rotation.y = side * BOW_WAVE_SPREAD
		arm.position = Vector3(0, WATER_Y, BOW) + Basis(Vector3.UP, arm.rotation.y) * Vector3(0, 0, BOW_WAVE_LENGTH * 0.5)
		add_child(arm)
		_bow_arms.append(arm)
	_spray = _make_spray()
	add_child(_spray)
	_splash = _make_spray()
	_splash.name = "BumpSplash"
	_splash.one_shot = true
	_splash.explosiveness = 0.9
	_splash.direction = Vector3.UP
	_splash.spread = 60.0
	add_child(_splash)
	_water = load(WATER_MATERIAL)

func _foam_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(FOAM, 0.0)
	return material

func _make_spray() -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	spray.name = "BowSpray"
	spray.amount = 24
	spray.lifetime = 0.6
	spray.emitting = false
	spray.local_coords = false
	spray.position = Vector3(0, 0.25, BOW - 0.4)
	spray.direction = Vector3(0, 1, -0.4)
	spray.spread = 35.0
	spray.initial_velocity_min = 1.5
	spray.initial_velocity_max = 2.8
	spray.gravity = Vector3(0, -6.0, 0)
	spray.scale_amount_min = 0.6
	spray.scale_amount_max = 1.2
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	spray.mesh = quad
	var material := _foam_material()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(FOAM, 0.35)
	spray.material_override = material
	return spray

# Spray where the hull hit a quay, more the harder it hit
func splash(at: Vector3, impact: float) -> void:
	if impact < SPLASH_FROM or _splash == null:
		return
	_splash.global_position = Vector3(at.x, 0.3, at.z)
	_splash.amount = roundi(lerpf(10.0, 24.0, impact))
	_splash.initial_velocity_max = lerpf(2.0, 4.0, impact)
	_splash.restart()

# speed_share: the barge's speed ahead as a share of its top speed, 0 to 1
func update(speed_share: float, delta: float) -> void:
	var barge := get_parent_node_3d()
	var stern := barge.global_transform * Vector3(0, 0, STERN)
	stern.y = WATER_Y
	trail.step(stern, barge.global_basis.x, speed_share, delta)
	_draw_ribbon()
	_bow_material.albedo_color.a = clampf(speed_share * 1.4 - 0.15, 0.0, 0.5)
	for arm in _bow_arms:
		arm.visible = _bow_material.albedo_color.a > 0.01
	_spray.emitting = WakeTrail.spraying(speed_share)
	_send_to_water(barge, speed_share)

func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	var pieces := trail.ribbon()
	if pieces.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for piece in pieces:
		var fade := Color(1, 1, 1, piece.alpha)
		_ribbon.surface_set_color(fade)
		_ribbon.surface_set_uv(Vector2(0, piece.life))
		_ribbon.surface_add_vertex(piece.left)
		_ribbon.surface_set_color(fade)
		_ribbon.surface_set_uv(Vector2(1, piece.life))
		_ribbon.surface_add_vertex(piece.right)
	_ribbon.surface_end()

func _send_to_water(barge: Node3D, speed_share: float) -> void:
	if _water == null:
		return
	var bow := barge.global_transform * Vector3(0, 0, BOW)
	var hull := Vector3(bow.x, bow.z, speed_share)
	if not WakeTrail.worth_sending(_sent, hull):
		return
	_sent = hull
	var stern := barge.global_transform * Vector3(0, 0, STERN)
	_water.set_shader_parameter(&"wake_line", Vector4(bow.x, bow.z, stern.x, stern.z))
	_water.set_shader_parameter(&"wake_share", speed_share)
