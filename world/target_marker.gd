class_name TargetMarker
extends Node3D
# What A will act on, lit up in the ward: an arrowhead bobbing over it, and a ring on the water or the deck under it

const COLOUR := Color(1.0, 0.74, 0.22)
const INK := Color(0.05, 0.05, 0.08)
const INK_WIDTH := 0.05
const BOB := 0.08
const EASE := 14.0
const FULL_SIZE_FROM := 7.0  # Metres from the camera: nearer it shrinks and further it grows, to look much the same
const SMALLEST := 0.2
const BIGGEST := 3.5
const ABOVE_HEAD := 2.25
const LOWER_CLOSE_UP := 0.45

var _arrow: MeshInstance3D
var _ring: MeshInstance3D
var _time := 0.0
var _goes_to := Vector3.INF
var _tall := ABOVE_HEAD

func _init() -> void:
	name = "TargetMarker"
	visible = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOUR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # So the arrow draws over its own ink edge
	material.no_depth_test = true
	material.render_priority = 10
	material.disable_fog = true
	var ink := material.duplicate() as StandardMaterial3D
	ink.albedo_color = INK
	ink.render_priority = 9
	_arrow = _part(_cone(0.26, 0.42), material)
	var edge := _part(_cone(0.26 + INK_WIDTH * 1.6, 0.42 + INK_WIDTH * 3.6), ink)
	edge.reparent(_arrow, false)
	edge.position.y = -INK_WIDTH * 0.7
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	var floor_material := material.duplicate() as StandardMaterial3D
	floor_material.no_depth_test = false
	_ring = _part(torus, floor_material)
	_ring.position.y = 0.06

static func _cone(radius: float, height: float) -> CylinderMesh:
	var cone := CylinderMesh.new()
	cone.top_radius = radius
	cone.bottom_radius = 0.0
	cone.height = height
	cone.radial_segments = 4
	cone.rings = 0
	return cone

func _part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

# at is the floor or water it stands on, tall how high its top is, wide the ring round it
func point_at(at: Vector3, tall := ABOVE_HEAD, wide := 0.55) -> void:
	if not visible or _goes_to == Vector3.INF:
		position = at
	visible = true
	_goes_to = at
	_ring.scale = Vector3(wide, 1.0, wide)
	_tall = tall

func put_out() -> void:
	visible = false
	_goes_to = Vector3.INF

func advance(delta: float) -> void:
	if not visible:
		return
	_time += delta
	position = position.lerp(_goes_to, 1.0 - exp(-EASE * delta))
	_arrow.rotation.y = _time * 1.6
	var camera := get_viewport().get_camera_3d()
	var size := clampf(global_position.distance_to(camera.global_position) / FULL_SIZE_FROM, SMALLEST, BIGGEST) if camera != null else 1.0
	_arrow.scale = Vector3.ONE * size
	_arrow.position.y = _tall - (1.0 - minf(size, 1.0)) * LOWER_CLOSE_UP + size * (0.15 + sin(_time * 3.2) * BOB)
