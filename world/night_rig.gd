class_name NightRig
extends Node3D
# The night haul's rig on the stern: a heavy cable off the winch head (the davit's sheave, or the drum's edge on a
# hand crank) down to a magnetic grab with two work lights. It only draws: TraceApp's rig signals drive it, and
# TerminalMode hands it the haul's progress. The grab goes under when a haul starts and rises with the record, its
# lights glowing up through the water as it nears the surface. A hit shakes the cable (harder for a bigger hit) and
# throws sparks off the winch head; the load lists the barge aft (Barge.list_aft) and, near the red, steams the
# rain off the drum. When the haul ends the grab comes up to the head and the rig stows.
# Lives on the barge's hull, so it bobs with it; head and drum are hull-local, from BargeDressing.

const DEPTH_SHOWN := 3.2  # Metres under the surface the grab hangs at the bottom of a haul
const CABLE_SEGMENTS := 10
const CABLE_RADIUS := 0.014
const SHAKE_FADE := 5.0  # Per second
const SHAKE_PER_HIT := 0.9  # Metres of sway for a hit the size of the whole load
const LIST_MAX := deg_to_rad(3.0)
const STEAM_FROM := 0.75  # Load where the drum starts to steam
const STOW_SECONDS := 1.4

var head := Vector3.ZERO  # Where the cable leaves the winch, hull-local
var drum := Vector3.ZERO
var barge: Barge
var hauling := false
var progress := 0.0  # 0 with the grab at the bottom, 1 at the surface (HaulSim.progress)
var line_load := 0.0  # 0 to 1
var shake := 0.0
var _time := 0.0
var _stow_left := -1.0  # Counting down while the grab comes up after a haul ends
var _grab_at := Vector3.ZERO  # Hull-local
var _segments: Array[MeshInstance3D] = []
var _grab: Node3D
var _lamp_material: StandardMaterial3D
var _glow_disc: MeshInstance3D  # The grab's lights showing through the water from below
var _sparks: CPUParticles3D
var _steam: CPUParticles3D

func _init(p_barge: Barge) -> void:
	barge = p_barge
	name = "NightRig"
	_build()
	visible = false

func is_out() -> bool:
	return visible

# A haul starting: the grab drops under
func begin() -> void:
	hauling = true
	_stow_left = -1.0
	progress = 0.0
	visible = true

func hit(size: float) -> void:
	shake = minf(shake + size * SHAKE_PER_HIT, 0.6)
	_sparks.restart()
	_sparks.emitting = true

func set_load(value: float) -> void:
	line_load = clampf(value, 0.0, 1.0)

# The haul is over (clean, messy or snapped): the grab comes up, or the parted cable is wound in, and it stows
func end(kind: String) -> void:
	hauling = false
	_stow_left = STOW_SECONDS
	if kind == HaulSim.SNAP:
		shake = 0.6

func stow() -> void:
	hauling = false
	_stow_left = -1.0
	line_load = 0.0
	visible = false
	if barge:
		barge.list_aft = 0.0

func grab_position() -> Vector3:
	return to_global(_grab_at)

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	shake *= exp(-SHAKE_FADE * delta)
	var surface := _surface_y()
	if hauling:
		_grab_at = Vector3(head.x, lerpf(surface - DEPTH_SHOWN, surface - 0.2, progress), head.z)
	elif _stow_left >= 0.0:
		_stow_left -= delta
		var t := 1.0 - clampf(_stow_left / STOW_SECONDS, 0.0, 1.0)
		_grab_at = _grab_at.lerp(head - Vector3(0, 0.35, 0), clampf(delta * 3.0, 0.0, 1.0))
		line_load = move_toward(line_load, 0.0, delta)
		if t >= 1.0:
			stow()
			return
	_draw_cable()
	_grab.position = _grab_at
	_grab.rotation.y = sin(_time * 0.7) * 0.3
	# The lamps light the water above them more the nearer the surface they come
	var under := surface - _grab_at.y
	_glow_disc.visible = under > 0.05
	_glow_disc.position = Vector3(_grab_at.x, surface + 0.02, _grab_at.z)
	(_glow_disc.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - under / DEPTH_SHOWN, 0.0, 1.0) * 0.55
	_glow_disc.scale = Vector3.ONE * lerpf(1.6, 0.8, clampf(1.0 - under / DEPTH_SHOWN, 0.0, 1.0))
	_lamp_material.emission_energy_multiplier = 3.0 + 1.5 * sin(_time * 3.0) * float(hauling)
	_steam.emitting = line_load >= STEAM_FROM
	if barge:
		barge.list_aft = LIST_MAX * line_load

# The water's surface in the hull's frame: the hull bobs, the canal doesn't
func _surface_y() -> float:
	return to_local(Vector3(global_position.x, 0.0, global_position.z)).y

# The cable from the head to the grab, sagging a little and swaying with the shake
func _draw_cable() -> void:
	var from := head
	var to := _grab_at + Vector3(0, 0.22, 0)
	var points: Array[Vector3] = []
	for i in CABLE_SEGMENTS + 1:
		var t := float(i) / CABLE_SEGMENTS
		var sway := sin(t * PI) * shake * sin(_time * 38.0 + t * 4.0)
		points.append(from.lerp(to, t) + Vector3(sway, 0, sway * 0.5))
	for i in CABLE_SEGMENTS:
		var a := points[i]
		var b := points[i + 1]
		var segment := _segments[i]
		var along := b - a
		var length := along.length()
		if length < 0.001:
			segment.visible = false
			continue
		segment.visible = true
		var up := along / length
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		segment.transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3(1, length, 1)), (a + b) * 0.5)

func _build() -> void:
	var cable_mesh := CylinderMesh.new()
	cable_mesh.top_radius = CABLE_RADIUS
	cable_mesh.bottom_radius = CABLE_RADIUS
	cable_mesh.height = 1.0
	cable_mesh.radial_segments = 5
	cable_mesh.rings = 1
	var cable_material := WardBuilder.flat_material(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	for i in CABLE_SEGMENTS:
		var segment := MeshInstance3D.new()
		segment.mesh = cable_mesh
		segment.material_override = cable_material
		add_child(segment)
		_segments.append(segment)
	# The grab: a squat magnet drum with a lifting eye and two work lights
	_grab = Node3D.new()
	add_child(_grab)
	var b := WardBuilder.new(_grab)
	b.cylinder(_grab, 0.2, 0.16, Vector3.ZERO, WardBuilder.flat_material(Color(0.12, 0.12, 0.13), 0.4, 0.7))
	b.cylinder(_grab, 0.21, 0.04, Vector3(0, -0.09, 0), WardBuilder.flat_material(Color(0.7, 0.12, 0.1), 0.5, 0.3))
	b.cylinder(_grab, 0.03, 0.14, Vector3(0, 0.15, 0), WardBuilder.flat_material(Color(0.25, 0.25, 0.27), 0.4, 0.7))
	_lamp_material = WardBuilder.glow_material(Color(1.0, 0.85, 0.55), 3.0)
	for side: float in [-1.0, 1.0]:
		b.sphere(_grab, 0.035, Vector3(side * 0.17, -0.02, 0.1), _lamp_material)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.55)
	lamp.light_energy = 1.6
	lamp.omni_range = 3.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, -0.1, 0.2)
	_grab.add_child(lamp)
	# The glow through the water: an additive disc on the surface over the grab
	_glow_disc = MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(1.0, 1.0)
	disc.orientation = PlaneMesh.FACE_Y
	_glow_disc.mesh = disc
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(1.0, 0.8, 0.45, 0.0)
	glow.albedo_texture = _radial_texture()
	_glow_disc.material_override = glow
	_glow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow_disc)
	_sparks = _particles(24, 0.45, Color(1.0, 0.7, 0.25), 0.02, true)
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 4.5
	_sparks.gravity = Vector3(0, -9.8, 0)
	_sparks.spread = 70.0
	_steam = _particles(18, 1.6, Color(0.8, 0.85, 0.9), 0.24, false)
	_steam.initial_velocity_min = 0.3
	_steam.initial_velocity_max = 0.6
	_steam.gravity = Vector3(0, 0.6, 0)
	_steam.spread = 25.0
	_steam.direction = Vector3.UP
	_steam.scale_amount_min = 1.0
	_steam.scale_amount_max = 2.5

func _particles(count: int, lifetime: float, colour: Color, size: float, one_shot: bool) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = count
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.emitting = false
	particles.explosiveness = 0.9 if one_shot else 0.0
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(colour.r, colour.g, colour.b, 0.8 if one_shot else 0.07)
	if not one_shot:
		material.albedo_texture = _radial_texture()
	quad.material = material
	particles.mesh = quad
	add_child(particles)
	return particles

# Places the head and the drum for the winch's tier (from BargeDressing), and the sparks and steam on them
func fit(p_head: Vector3, p_drum: Vector3) -> void:
	head = p_head
	drum = p_drum
	_sparks.position = head
	_steam.position = drum + Vector3(0, 0.12, 0)
	_grab_at = head - Vector3(0, 0.35, 0)

static var _radial: GradientTexture2D

static func _radial_texture() -> GradientTexture2D:
	if _radial == null:
		_radial = GradientTexture2D.new()
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(1.0, 0.5)
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		_radial.gradient = gradient
	return _radial
