class_name Barge
extends Node3D
# Your home on the water: a little barge with a cabin, some pot plants and a lantern. It drifts where the stick
# points (relative to the camera), turns to face the way it's going, and bobs on the rain-chopped water.
# It also carries the fisher, the rod, the line and the float.

const MAX_SPEED := 7.0  # With the starter outboard; engine upgrades raise max_speed and accel
const ACCEL := 5.0
const DRAG := 2.2
const TURN_SPEED := 2.6

var max_speed := MAX_SPEED
var accel := ACCEL
var velocity := Vector3.ZERO
var can_move := true
var heading := 0.0  # Radians about Y; 0 faces -z (north)
var bob_time := 0.0

var hull: Node3D
var fisher: Node3D  # Hidden while the fisher is ashore (the Walker carries them then)
var rod_tip: Node3D
var bobber: MeshInstance3D
var line_mesh: ImmediateMesh
var bobber_target := Vector3.ZERO
var line_out := false
var dressing: BargeDressing  # What the upgrades look like
var terminal_screen: MeshInstance3D  # The aft terminal's screen on the cabin wall (see mount_terminal)

func _ready() -> void:
	_build()

func _build() -> void:
	hull = Node3D.new()
	add_child(hull)
	var b := WardBuilder.new(self)
	_build_boat()
	# The fisher (FigureKit), in a mustard raincoat with the hood up, on the fishing platform at the bow
	fisher = Node3D.new()
	fisher.position = BOW_DECK
	hull.add_child(fisher)
	fisher.add_child(FigureKit.make(FisherFigure.spec(FigureKit.Pose.FISH)))
	# The rod, angled out over the bow
	var rod := Node3D.new()
	rod.position = Vector3(0.22, 0.98, -0.3)  # In the fisher's hands
	rod.rotation.x = -0.9
	fisher.add_child(rod)
	b.cylinder(rod, 0.025, 2.6, Vector3(0, 1.3, 0), WardBuilder.flat_material(Color(0.1, 0.1, 0.1), 0.4, 0.6))
	rod_tip = Node3D.new()
	rod_tip.position = Vector3(0, 2.6, 0)
	rod.add_child(rod_tip)
	b.sphere(rod_tip, 0.04, Vector3.ZERO, WardBuilder.glow_material(Color(0.3, 1.0, 0.9), WardBuilder.EMISSION_SIGN))
	# The float and line live in world space, not on the barge
	bobber = MeshInstance3D.new()
	var bob_mesh := SphereMesh.new()
	bob_mesh.radius = 0.14
	bob_mesh.height = 0.28
	bobber.mesh = bob_mesh
	bobber.material_override = WardBuilder.glow_material(Color(1.0, 0.3, 0.5), WardBuilder.EMISSION_SIGN)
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
	dressing = BargeDressing.new()
	dressing.name = "Dressing"
	dressing.rod = rod_tip.get_parent()
	hull.add_child(dressing)
	dress({}, [])

# Shows and applies the upgrades: levels is upgrade id -> tiers bought, tank the fish in the aquarium
func dress(levels: Dictionary, tank: Array) -> void:
	max_speed = Upgrades.stat(levels, "engine", "speed", MAX_SPEED)
	accel = Upgrades.stat(levels, "engine", "accel", ACCEL)
	dressing.rebuild(levels, tank)

# move: the stick, x right and y down, already relative to the camera's view (-z is up the screen)
func drive(move: Vector2, delta: float) -> void:
	if not can_move:
		move = Vector2.ZERO
	var want := Vector3(move.x, 0, move.y) * max_speed
	if want.length() > 0.1:
		velocity = velocity.move_toward(want, accel * delta)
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

# The boat itself: the Kenney houseboat (CC0, assets/kenney/watercraft) in the wet night material, lived in. You
# fish from a little plank platform built out over the bow; the cabin roof holds a tarp, crates, pot plants, a rope coil and a
# lamp (the cooler, engine and everything you buy come from BargeDressing), with string lights from a bow lantern back over the roof.
const TERMINAL_SCREEN_SHADER := preload("res://terminal/terminal_screen_material.gdshader")
const AFT_TERMINAL := Vector3(0.45, 1.0 * 1.1 - 0.12 + 1.15, 1.97)  # On the cabin's aft wall, above the radio's crate

# The aft terminal: a screen in a dark bezel on the cabin's aft wall, starboard of the door and clear of everything
# the stern deck can hold (deck chair, tip jar, radio, engine). It shows the terminal's viewport.
func mount_terminal(screen_texture: Texture2D) -> void:
	var bezel := MeshInstance3D.new()
	bezel.name = "AftTerminalBezel"
	var bezel_box := BoxMesh.new()
	bezel_box.size = Vector3(0.58, 0.39, 0.05)
	bezel.mesh = bezel_box
	bezel.material_override = WardBuilder.flat_material(Color(0.08, 0.09, 0.1), 0.6)
	bezel.position = AFT_TERMINAL
	hull.add_child(bezel)
	terminal_screen = MeshInstance3D.new()
	terminal_screen.name = "TerminalScreen"
	var screen_quad := QuadMesh.new()
	screen_quad.size = Vector2(0.5, 0.3125)  # The terminal's 16:10
	terminal_screen.mesh = screen_quad
	var screen_material := ShaderMaterial.new()
	screen_material.shader = TERMINAL_SCREEN_SHADER
	screen_material.set_shader_parameter("screen_texture", screen_texture)
	terminal_screen.material_override = screen_material
	terminal_screen.position = AFT_TERMINAL + Vector3(0, 0, 0.03)  # Just proud of the bezel, facing aft (+z)
	hull.add_child(terminal_screen)

const BOAT_SCALE := 1.1
const ROOF_Y := 2.0 * BOAT_SCALE - 0.12  # The model's roof is 2 units up; it sits 0.12 m low in the water
const BOW_DECK := Vector3(0, 1.0 * BOAT_SCALE - 0.12 + 0.06, -2.45)  # Top of the fishing platform, level with the gunwale

func _build_boat() -> void:
	var kit := DistrictKit.new(41)
	var M := kit.M
	var G := kit.G
	var paint := kit.paint
	var metal := kit.metal
	var glow := kit.glow
	var boat := KenneyKit.spawn("watercraft", "boat-house-a", Color(0.6, 0.56, 0.54), false)
	boat.scale = Vector3.ONE * BOAT_SCALE
	boat.position = Vector3(0, -0.12, 0)
	hull.add_child(boat)
	var r := ROOF_Y
	M.add_box(Vector3(1.5, 0.04, 1.6), Vector3(0.1, r + 0.02, 0.8), paint, Color(0.12, 0.2, 0.22), 0.02, Vector3(0, 0.05, 0.02))
	for c in [[Vector3(-0.55, 0, 1.3), Color(0.35, 0.22, 0.12)], [Vector3(-0.55, 0.4, 1.3), Color(0.4, 0.26, 0.14)], [Vector3(0.5, 0, 0.9), Color(0.12, 0.3, 0.45)]]:
		M.add_box(Vector3(0.45, 0.38, 0.45), Vector3(c[0].x, r + 0.21 + c[0].y, c[0].z), paint, c[1], 0.03, Vector3(0, kit.rng.randf() * 0.5, 0))
	for pp in [Vector3(0.62, 0, 1.6), Vector3(0.68, 0, 1.25)]:  # The front of the roof is kept for the tank
		var pot := Vector3(pp.x, r + 0.14, pp.z)
		M.add(DistrictKit.cyl(0.15, 0.11, 0.26, 8), DistrictKit.at(pot), paint, Color(0.5, 0.22, 0.1))
		M.add(DistrictKit.ball(0.24, 6), DistrictKit.at(pot + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), paint, Color(0.1, 0.28, 0.12))
	var rope := TorusMesh.new()
	rope.inner_radius = 0.12
	rope.outer_radius = 0.2
	rope.rings = 10
	rope.ring_segments = 5
	M.add(rope, DistrictKit.at(Vector3(-0.1, r + 0.05, 0.98)), paint, Color(0.55, 0.45, 0.3))
	var lamp_p := Vector3(-0.65, r, 0.9)
	M.add(DistrictKit.cyl(0.015, 0.02, 0.6, 5), DistrictKit.at(lamp_p + Vector3(0, 0.3, 0)), metal, Color(0.1, 0.1, 0.1))
	G.add(DistrictKit.cyl(0.07, 0.09, 0.16, 8), DistrictKit.at(lamp_p + Vector3(0, 0.66, 0)), glow, Color(1.0, 0.7, 0.4, 1.0))
	kit.omni(hull, lamp_p + Vector3(0, 0.7, 0), Color(1.0, 0.68, 0.4), 0.9, 3.5, 0.8)
	# The fishing platform: planks on two bearers, out past the bow, with a low rail round the front
	var deck_y := BOW_DECK.y - 0.03
	for k in 5:
		M.add_box(Vector3(1.3, 0.05, 0.19), Vector3(0, deck_y, -2.05 - k * 0.2), paint, Color(0.45, 0.32, 0.2) * kit.rng.randf_range(0.8, 1.1), 0.015)
	for x in [-0.5, 0.5]:
		M.add_box(Vector3(0.08, 0.1, 1.1), Vector3(x, deck_y - 0.08, -2.4), paint, Color(0.25, 0.17, 0.1), 0.01)
	var rail := PackedVector3Array([Vector3(-0.62, deck_y + 0.55, -2.05), Vector3(-0.62, deck_y + 0.55, -2.92),
		Vector3(0.62, deck_y + 0.55, -2.92), Vector3(0.62, deck_y + 0.55, -2.05)])
	M.add(ProcMesh.tube(rail, 0.022, 5), Transform3D.IDENTITY, metal, Color(0.12, 0.13, 0.14))
	for p in [Vector3(-0.62, 0, -2.92), Vector3(0.62, 0, -2.92), Vector3(-0.62, 0, -2.5), Vector3(0.62, 0, -2.5)]:
		M.add(DistrictKit.cyl(0.02, 0.02, 0.55, 5), DistrictKit.at(Vector3(p.x, deck_y + 0.28, p.z)), metal, Color(0.12, 0.13, 0.14))
	M.add(DistrictKit.cyl(0.16, 0.13, 0.3, 10), DistrictKit.at(Vector3(-0.42, deck_y + 0.17, -2.15)), metal, Color(0.25, 0.45, 0.55))  # Bait bucket
	# Bow lantern on a short mast at the platform's corner, and string lights back over the roof to a stern pole
	var bow := Vector3(0.62, deck_y + 0.5, -2.92)
	M.add(DistrictKit.cyl(0.03, 0.04, 0.9, 6), DistrictKit.at(bow + Vector3(0, 0.45, 0)), metal, Color(0.15, 0.12, 0.1))
	G.add(DistrictKit.ball(0.1, 8), DistrictKit.at(bow + Vector3(0, 0.95, 0)), glow, Color(1.0, 0.65, 0.3, 1.6))
	var stern := Vector3(0.8, r, 1.95)
	M.add(DistrictKit.cyl(0.02, 0.025, 1.1, 5), DistrictKit.at(stern + Vector3(0, 0.55, 0)), metal, Color(0.1, 0.1, 0.1))
	var string := ProcMesh.catenary(bow + Vector3(0, 1.0, 0), stern + Vector3(0, 1.1, 0), 0.3, 14)
	M.add(ProcMesh.tube(string, 0.006, 3), Transform3D.IDENTITY, metal, Color(0.02, 0.02, 0.02))
	for k in range(1, string.size() - 1):
		var bc: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.35, 0.3), Color(0.5, 0.9, 0.8)][k % 3]
		G.add(DistrictKit.ball(0.045, 6), DistrictKit.at(string[k] + Vector3(0, -0.05, 0)), glow, Color(bc.r, bc.g, bc.b, 1.2))
	var lantern := kit.omni(hull, bow + Vector3(0, 0.95, 0), Color(1.0, 0.62, 0.3), 1.8, 5.0, 1.5)
	lantern.shadow_enabled = true
	kit.omni(hull, Vector3(1.2, 3.8, 3.4), Color(1.0, 0.72, 0.5), 1.4, 5.5, 0.3)
	kit.commit(hull)
