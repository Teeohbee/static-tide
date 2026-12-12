class_name Barge
extends Node3D
# Your home on the water: a little barge with a cabin, some pot plants and a lantern. It drifts where the stick
# points (relative to the camera), turns to face the way it's going, and bobs on the rain-chopped water.
# It also carries the fisher, the rod, the line and the float.

const MAX_SPEED := 7.0
const ACCEL := 5.0
const DRAG := 2.2
const TURN_SPEED := 2.6

var velocity := Vector3.ZERO
var can_move := true
var heading := 0.0  # Radians about Y; 0 faces -z (north)
var bob_time := 0.0

var hull: Node3D
var fisher: Node3D
var rod_tip: Node3D
var bobber: MeshInstance3D
var line_mesh: ImmediateMesh
var bobber_target := Vector3.ZERO
var line_out := false

func _ready() -> void:
	_build()

func _build() -> void:
	hull = Node3D.new()
	add_child(hull)
	var b := WardBuilder.new(self)
	_build_boat()
	# The fisher, in a yellow raincoat, on the foredeck
	fisher = Node3D.new()
	fisher.position = Vector3(0, 0.58, -1.3)
	hull.add_child(fisher)
	var coat := CapsuleMesh.new()
	coat.radius = 0.3
	coat.height = 1.2
	var coat_mi := MeshInstance3D.new()
	coat_mi.mesh = coat
	coat_mi.material_override = WardBuilder.flat_material(Color(0.95, 0.75, 0.15), 0.5)
	coat_mi.position.y = 0.6
	fisher.add_child(coat_mi)
	b.sphere(fisher, 0.22, Vector3(0, 1.38, 0), WardBuilder.flat_material(Color(0.8, 0.6, 0.45), 0.7))
	var hood := b.sphere(fisher, 0.26, Vector3(0, 1.45, 0.04), WardBuilder.flat_material(Color(0.95, 0.75, 0.15), 0.5))
	hood.scale = Vector3(1, 0.8, 1)
	# The rod, angled out over the bow
	var rod := Node3D.new()
	rod.position = Vector3(0.3, 0.9, -0.2)
	rod.rotation.x = -0.9
	fisher.add_child(rod)
	b.cylinder(rod, 0.025, 2.6, Vector3(0, 1.3, 0), WardBuilder.flat_material(Color(0.1, 0.1, 0.1), 0.4, 0.6))
	rod_tip = Node3D.new()
	rod_tip.position = Vector3(0, 2.6, 0)
	rod.add_child(rod_tip)
	b.sphere(rod_tip, 0.04, Vector3.ZERO, WardBuilder.glow_material(Color(0.3, 1.0, 0.9), 3.0))
	# The float and line live in world space, not on the barge
	bobber = MeshInstance3D.new()
	var bob_mesh := SphereMesh.new()
	bob_mesh.radius = 0.14
	bob_mesh.height = 0.28
	bobber.mesh = bob_mesh
	bobber.material_override = WardBuilder.glow_material(Color(1.0, 0.3, 0.5), 3.0)
	bobber.top_level = true
	bobber.visible = false
	add_child(bobber)
	line_mesh = ImmediateMesh.new()
	var line := MeshInstance3D.new()
	line.mesh = line_mesh
	line.top_level = true
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(0.7, 0.9, 1.0, 0.6)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line.material_override = line_material
	add_child(line)

# move: the stick, x right and y down, already relative to the camera's view (-z is up the screen)
func drive(move: Vector2, delta: float) -> void:
	if not can_move:
		move = Vector2.ZERO
	var want := Vector3(move.x, 0, move.y) * MAX_SPEED
	if want.length() > 0.1:
		velocity = velocity.move_toward(want, ACCEL * delta)
		var target_heading := atan2(-want.x, -want.z)
		heading = lerp_angle(heading, target_heading, clampf(TURN_SPEED * delta, 0.0, 1.0))
	else:
		velocity = velocity.move_toward(Vector3.ZERO, DRAG * delta)
	var next := position + velocity * delta
	# Stay on the water: slide along the quay walls by trying each axis on its own
	if not WardBuilder.in_water(next):
		var only_x := Vector3(next.x, position.y, position.z)
		var only_z := Vector3(position.x, position.y, next.z)
		if WardBuilder.in_water(only_x):
			next = only_x
			velocity.z = 0
		elif WardBuilder.in_water(only_z):
			next = only_z
			velocity.x = 0
		else:
			next = position
			velocity = Vector3.ZERO
	position = Vector3(next.x, 0, next.z)

func _process(delta: float) -> void:
	bob_time += delta
	rotation.y = heading
	hull.position.y = sin(bob_time * 1.3) * 0.06
	hull.rotation.z = sin(bob_time * 0.9) * 0.025
	hull.rotation.x = sin(bob_time * 1.1 + 1.0) * 0.02
	_draw_line()

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

# Where the float lands for a cast of this many metres: scaled down so it stays in the canal
func cast_point(distance: float) -> Vector3:
	return global_position + forward() * (2.5 + clampf(distance * 0.3, 0.0, 6.0))

func show_line(at: Vector3) -> void:
	line_out = true
	bobber.visible = true
	bobber_target = at
	bobber.global_position = at

func hide_line() -> void:
	line_out = false
	bobber.visible = false

func _draw_line() -> void:
	line_mesh.clear_surfaces()
	if not line_out:
		return
	var from := rod_tip.global_position
	var to := bobber.global_position
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var t := i / 12.0
		var p := from.lerp(to, t)
		p.y -= sin(t * PI) * 0.6  # A little sag
		line_mesh.surface_add_vertex(p)
	line_mesh.surface_end()

# The boat itself, from the look-dev kit: a lofted red hull with a rub-rail, plank deck, a teal cabin with round
# lit portholes and a stovepipe, tyre fenders, pot plants, and a bow mast with string lights back to the chimney
func _build_boat() -> void:
	var kit := DistrictKit.new(41)
	var M := kit.M
	var G := kit.G
	var paint := kit.paint
	var metal := kit.metal
	var glow := kit.glow
	var p := Vector3(0, -0.55, 0)
	M.add(ProcMesh.hull(5.4, 2.3, 0.9), DistrictKit.at(p + Vector3(0, 0.55, 0)), paint, Color(0.5, 0.13, 0.08))
	var rail := PackedVector3Array()
	for k in 15:
		var t := float(k) / 14.0
		var z := 2.7 - t * 5.4
		var w := 1.15 * (1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 1.8) * 0.97)
		rail.append(p + Vector3(-w, 0.57 + pow(t, 3.0) * 0.31, z))
	var rail_r := PackedVector3Array()
	for v in rail:
		rail_r.append(Vector3(-v.x, v.y, v.z))
	rail_r.reverse()
	M.add(ProcMesh.tube(rail + rail_r, 0.06, 6), Transform3D.IDENTITY, paint, Color(0.15, 0.1, 0.07))
	for k in 7:
		M.add_box(Vector3(0.28, 0.05, 4.2), p + Vector3(-0.84 + k * 0.28, 0.55, 0.4), paint, Color(0.45, 0.32, 0.2) * kit.rng.randf_range(0.8, 1.1), 0.015)
	var cab := p + Vector3(0, 1.15, 1.25)
	M.add_box(Vector3(1.6, 1.15, 1.9), cab, paint, Color(0.2, 0.42, 0.45), 0.08)
	M.add_box(Vector3(1.85, 0.1, 2.2), cab + Vector3(0, 0.63, 0), paint, Color(0.85, 0.82, 0.75), 0.05)
	for sx in [-0.81, 0.81]:
		for dz in [-0.4, 0.4]:
			G.add(DistrictKit.cyl(0.13, 0.13, 0.03, 12), DistrictKit.at(cab + Vector3(sx, 0.1, dz), Vector3(0, 0, PI * 0.5)), glow, Color(1.0, 0.7, 0.4, 0.8))
	M.add_box(Vector3(0.7, 0.95, 0.05), cab + Vector3(0, -0.07, -0.96), paint, Color(0.35, 0.2, 0.12), 0.03)
	G.add_box(Vector3(0.4, 0.25, 0.02), cab + Vector3(0, 0.15, -0.99), glow, Color(1.0, 0.7, 0.4, 0.8), 0.01)
	G.add_box(Vector3(0.9, 0.4, 0.02), cab + Vector3(0, 0.15, 0.96), glow, Color(1.0, 0.68, 0.38, 0.22), 0.01)
	for sx in [-0.6, 0.6]:
		M.add_box(Vector3(0.28, 0.48, 0.04), cab + Vector3(sx, 0.15, 0.97), paint, Color(0.55, 0.2, 0.12), 0.01)
	G.add(DistrictKit.ball(0.08, 8), DistrictKit.at(p + Vector3(-0.8, 1.0, 2.6)), glow, Color(1.0, 0.65, 0.3, 1.4))
	M.add(DistrictKit.cyl(0.02, 0.02, 0.45, 5), DistrictKit.at(p + Vector3(-0.8, 0.78, 2.6)), metal, Color(0.1, 0.1, 0.1))
	var ch := cab + Vector3(0.5, 0.68, 0.5)
	M.add(DistrictKit.cyl(0.07, 0.07, 0.8, 8), DistrictKit.at(ch + Vector3(0, 0.4, 0)), metal, Color(0.15, 0.15, 0.15))
	M.add(DistrictKit.cyl(0.16, 0.1, 0.1, 8), DistrictKit.at(ch + Vector3(0, 0.85, 0)), metal, Color(0.15, 0.15, 0.15))
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.12
	tyre.outer_radius = 0.24
	tyre.rings = 10
	tyre.ring_segments = 6
	for sx in [-1.0, 1.0]:
		for dz in [-1.2, 0.0, 1.2]:
			M.add(tyre, DistrictKit.at(p + Vector3(sx * 1.2, 0.3, dz), Vector3(0, 0, PI * 0.5)), paint, Color(0.05, 0.05, 0.05))
	for pp in [Vector3(-0.6, 0.72, -0.5), Vector3(0.65, 0.72, 0.1), Vector3(-0.55, 0.72, 0.1)]:
		M.add(DistrictKit.cyl(0.17, 0.12, 0.3, 8), DistrictKit.at(p + pp), paint, Color(0.55, 0.25, 0.12))
		M.add(DistrictKit.ball(0.25, 6), DistrictKit.at(p + pp + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.75, 1)), paint, Color(0.12, 0.3, 0.12))
	M.add(DistrictKit.cyl(0.16, 0.13, 0.3, 10), DistrictKit.at(p + Vector3(0.5, 0.73, -0.4)), metal, Color(0.25, 0.45, 0.55))
	var mast := p + Vector3(0, 0.6, -2.25)
	M.add(DistrictKit.cyl(0.035, 0.045, 1.6, 6), DistrictKit.at(mast + Vector3(0, 0.8, 0)), metal, Color(0.15, 0.12, 0.1))
	G.add(DistrictKit.ball(0.11, 8), DistrictKit.at(mast + Vector3(0, 1.5, 0)), glow, Color(1.0, 0.65, 0.3, 1.6))
	var string := ProcMesh.catenary(mast + Vector3(0, 1.6, 0), ch + Vector3(0, 0.85, 0), 0.35, 12)
	M.add(ProcMesh.tube(string, 0.006, 3), Transform3D.IDENTITY, metal, Color(0.02, 0.02, 0.02))
	for k in range(1, string.size() - 1):
		var bc: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.35, 0.3), Color(0.5, 0.9, 0.8)][k % 3]
		G.add(DistrictKit.ball(0.045, 6), DistrictKit.at(string[k] + Vector3(0, -0.05, 0)), glow, Color(bc.r, bc.g, bc.b, 1.2))
	kit.omni(hull, mast + Vector3(0, 1.45, 0), Color(1.0, 0.62, 0.3), 1.8, 5.0, 1.5)
	kit.omni(hull, p + Vector3(1.2, 3.2, 3.0), Color(1.0, 0.72, 0.5), 1.6, 5.5, 0.3)
	kit.commit(hull)
