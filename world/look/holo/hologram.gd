class_name Hologram
extends MeshInstance3D
# A district's hologram (hologram.gdshader) over a landmark: the shrine's koi, Rui's noodle bowl, TIDEWARDEN's mark

const SEEN_FROM := 140.0
const JITTER := 0.1  # The shader's glitch shifts it up to 0.08 sideways

static func make(shape: Mesh, tint: Color) -> Hologram:
	var holo := Hologram.new()
	holo.mesh = shape
	# The shader turns it about Y, so cull against the whole turn
	var box := shape.get_aabb()
	var reach := Vector2(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z))).length() + JITTER
	holo.custom_aabb = AABB(Vector3(-reach, box.position.y - 0.1, -reach), Vector3(reach * 2.0, box.size.y + 0.2, reach * 2.0))
	var m := ShaderMaterial.new()
	m.shader = load("res://world/look/holo/hologram.gdshader")
	m.set_shader_parameter(&"tint", tint)
	holo.material_override = m
	holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo.visibility_range_end = SEEN_FROM
	return holo

static func koi() -> Mesh:
	var st := _begin()
	_part(st, _sphere(1.0, 0.5), Transform3D(Basis.from_scale(Vector3(2.0, 0.75, 0.6)), Vector3.ZERO))
	var tail := PrismMesh.new()
	tail.size = Vector3(1.4, 1.2, 0.1)
	_part(st, tail, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-2.4, 0, 0)))
	for side: float in [-1.0, 1.0]:
		var fin := PrismMesh.new()
		fin.size = Vector3(0.6, 0.7, 0.05)
		_part(st, fin, Transform3D(Basis(Vector3.RIGHT, side * 1.2), Vector3(0.3, -0.4, side * 0.4)))
	return st.commit()

static func noodle_bowl() -> Mesh:
	var st := _begin()
	var bowl := _sphere(1.2, 1.2)
	bowl.is_hemisphere = true
	_part(st, bowl, Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO))
	var rim := TorusMesh.new()
	rim.inner_radius = 1.1
	rim.outer_radius = 1.25
	_part(st, rim, Transform3D.IDENTITY)
	for k in 2:
		var stick := CylinderMesh.new()
		stick.top_radius = 0.04
		stick.bottom_radius = 0.05
		stick.height = 2.6
		_part(st, stick, Transform3D(Basis(Vector3.BACK, -0.5 - k * 0.12), Vector3(0.5 + k * 0.2, 1.0, 0.1 * k)))
	for k in 3:
		var wisp := _sphere(0.18, 0.18)
		_part(st, wisp, Transform3D(Basis.from_scale(Vector3(1, 2.5, 1)), Vector3(-0.5 + k * 0.45, 0.9 + k * 0.35, 0)))
	return st.commit()

static func tide_mark() -> Mesh:
	var st := _begin()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.7
	ring.outer_radius = 1.95
	_part(st, ring, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	for k in 3:
		var tooth := PrismMesh.new()
		tooth.size = Vector3(0.9, 0.8, 0.15)
		_part(st, tooth, Transform3D(Basis.IDENTITY, Vector3(-1.0 + k, -0.35 + 0.2 * (k % 2), 0)))
	var bar := BoxMesh.new()
	bar.size = Vector3(3.0, 0.18, 0.15)
	_part(st, bar, Transform3D(Basis.IDENTITY, Vector3(0, -0.95, 0)))
	return st.commit()

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _sphere(radius: float, height_half: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = height_half * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s

static func _part(st: SurfaceTool, part_mesh: Mesh, xf: Transform3D) -> void:
	st.append_from(part_mesh, 0, xf)
