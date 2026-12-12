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
	var wood := WardBuilder.flat_material(Color(0.2, 0.13, 0.1), 0.85)
	var paint := WardBuilder.flat_material(Color(0.1, 0.28, 0.3), 0.6)
	b.box(hull, Vector3(2.6, 0.7, 6.0), Vector3(0, 0.15, 0), paint)
	b.box(hull, Vector3(2.4, 0.08, 5.8), Vector3(0, 0.52, 0), wood)
	b.box(hull, Vector3(2.0, 0.5, 0.9), Vector3(0, 0.1, -3.2), paint)  # Bow
	# The cabin, with a warm window
	b.box(hull, Vector3(2.0, 1.5, 2.2), Vector3(0, 1.3, 1.4), WardBuilder.flat_material(Color(0.32, 0.3, 0.28), 0.8))
	b.box(hull, Vector3(2.3, 0.12, 2.6), Vector3(0, 2.1, 1.4), WardBuilder.flat_material(Color(0.12, 0.12, 0.14), 0.5, 0.4))
	b.box(hull, Vector3(1.2, 0.6, 0.05), Vector3(0, 1.4, 0.27), WardBuilder.glow_material(Color(1.0, 0.7, 0.4), 1.6))
	# Pot plants on the roof and deck
	for p in [Vector3(-0.7, 2.35, 1.0), Vector3(0.6, 2.35, 1.8), Vector3(-0.9, 0.85, -2.2)]:
		b.cylinder(hull, 0.18, 0.3, p - Vector3(0, 0.15, 0), WardBuilder.flat_material(Color(0.5, 0.25, 0.15)))
		b.sphere(hull, 0.28, p + Vector3(0, 0.12, 0), WardBuilder.flat_material(Color(0.15, 0.45, 0.2), 0.9))
	# A lantern on a pole at the stern
	b.cylinder(hull, 0.04, 2.0, Vector3(0.9, 1.5, 2.7), wood)
	b.sphere(hull, 0.16, Vector3(0.9, 2.5, 2.7), WardBuilder.glow_material(Color(1.0, 0.75, 0.4), 3.0))
	b.light(hull, Color(1.0, 0.7, 0.4), Vector3(0.9, 2.4, 2.7), 2.0, 7.0)
	# The fisher, in a yellow raincoat, on the foredeck
	fisher = Node3D.new()
	fisher.position = Vector3(0, 0.56, -1.4)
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
