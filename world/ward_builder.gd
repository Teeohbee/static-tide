class_name WardBuilder
extends RefCounted
# Builds the Saltlight Ward out of boxes, lights and shaders: canals, quays, towers, neon, the stalls and the
# locals. No imported art, so the whole district is in this file and the shaders beside it.
#
# Layout (metres, water at y = 0, north is -z):
#   the main canal runs east-west, x -52..52, z -6.5..6.5
#   a side canal runs north from it, x 21.5..32.5, z -48..-6, to the storm drain
#   the Market Dock is at the west end, the old shrine mid-canal, the Storm Drain at the side canal's head

const WATER_RECTS := [Rect2(-58, -6.5, 116, 13), Rect2(21.5, -48, 11, 42.5)]
const SPOTS := {
	"canal": Vector3(-4, 0, -2.0),
	"market": Vector3(-42, 0, -2),
	"drain": Vector3(27, 0, -41),
}
const LOCALS := {
	"rui": Vector3(-46, 0, -5.5),
	"hex": Vector3(31, 0, -52.2),
}
const BARGE_START := Vector3(10, 0, 1.5)
const QUAY_HEIGHT := 0.7

const NEON := {
	"cyan": Color(0.2, 0.95, 1.0),
	"pink": Color(1.0, 0.25, 0.7),
	"amber": Color(1.0, 0.6, 0.2),
	"violet": Color(0.6, 0.35, 1.0),
	"green": Color(0.3, 1.0, 0.5),
	"red": Color(1.0, 0.2, 0.25),
}

var root: Node3D
var rng := RandomNumberGenerator.new()
var building_material: ShaderMaterial
var window_materials: Array[ShaderMaterial] = []
var sign_lights: Array[OmniLight3D] = []
var spot_markers: Dictionary = {}
var locals: Dictionary = {}
var koi_lights: Node3D

func _init(p_root: Node3D) -> void:
	root = p_root
	rng.seed = 2077

func build() -> void:
	_build_water()
	_build_quays_and_towers()
	_build_market_dock()
	_build_shrine()
	_build_storm_drain()
	_build_signs()
	_build_spot_markers()
	_build_koi()

static func in_water(p: Vector3, margin := 1.6) -> bool:
	for rect: Rect2 in WATER_RECTS:
		var inner := rect.grow(-margin)
		if inner.has_point(Vector2(p.x, p.z)):
			return true
	return false

# --- Helpers ---

static func flat_material(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

static func glow_material(color: Color, energy := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_y := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

func light(parent: Node3D, color: Color, pos: Vector3, energy := 2.0, range_m := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.4
	l.position = pos
	parent.add_child(l)
	return l

func neon_text(parent: Node3D, text: String, color: Color, pos: Vector3, rot_y: float, size := 1.0) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = 0.012 * size
	label.outline_size = 18
	label.modulate = Color(color.r * 2.2, color.g * 2.2, color.b * 2.2)
	label.outline_modulate = Color(color.r, color.g, color.b, 0.35)
	label.shaded = false
	label.double_sided = false
	label.position = pos
	label.rotation.y = rot_y
	parent.add_child(label)
	sign_lights.append(light(parent, color, pos + Vector3(sin(rot_y), 0, cos(rot_y)) * 1.5, 2.5, 10.0))
	return label

# --- Water ---

func _build_water() -> void:
	var water_material := ShaderMaterial.new()
	water_material.shader = load("res://world/shaders/water.gdshader")
	var ripples := NoiseTexture2D.new()
	ripples.width = 256
	ripples.height = 256
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 6.0
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	ripples.noise = noise
	water_material.set_shader_parameter("ripple_noise", ripples)
	var drops := NoiseTexture2D.new()
	drops.width = 64
	drops.height = 64
	drops.seamless = true
	var drop_noise := FastNoiseLite.new()
	drop_noise.noise_type = FastNoiseLite.TYPE_VALUE
	drop_noise.frequency = 0.9
	drops.noise = drop_noise
	water_material.set_shader_parameter("drop_noise", drops)
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 140)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = plane
	water.material_override = water_material
	water.position = Vector3(0, 0, -20)
	root.add_child(water)

# --- Quays and towers ---

func _new_building_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/building.gdshader")
	m.set_shader_parameter("seed", rng.randf() * 100.0)
	var tones := [Color(0.06, 0.05, 0.09), Color(0.05, 0.07, 0.09), Color(0.08, 0.06, 0.07), Color(0.04, 0.05, 0.06)]
	m.set_shader_parameter("wall_color", tones[rng.randi() % tones.size()])
	window_materials.append(m)
	return m

func _build_quays_and_towers() -> void:
	var quay_material := flat_material(Color(0.12, 0.12, 0.14), 0.35, 0.1)
	var edge_material := glow_material(NEON.cyan, 1.2)
	var quays := Node3D.new()
	quays.name = "Quays"
	root.add_child(quays)
	# Quays: the stone walkways along each bank, with a thin light strip at the water's edge
	var strips := [
		[Vector3(-60, 0, -12.5), Vector3(81.5, 0, 6)],  # north bank, west of the side canal
		[Vector3(32.5, 0, -12.5), Vector3(27.5, 0, 6)],  # north bank, east of the side canal
		[Vector3(-60, 0, 6.5), Vector3(120, 0, 6)],  # south bank
		[Vector3(16.5, 0, -52), Vector3(5, 0, 40)],  # side canal, west
		[Vector3(32.5, 0, -52), Vector3(5, 0, 40)],  # side canal, east
		[Vector3(16.5, 0, -56), Vector3(21, 0, 5.5)],  # behind the storm drain
	]
	for s in strips:
		var start: Vector3 = s[0]
		var size: Vector3 = s[1]
		box(quays, Vector3(size.x, QUAY_HEIGHT * 2, size.z), start + Vector3(size.x / 2, 0, size.z / 2), quay_material)
	# Water-edge light strips
	box(quays, Vector3(73.5, 0.06, 0.08), Vector3(-15.25, QUAY_HEIGHT + 0.03, -6.55), edge_material)
	box(quays, Vector3(19.5, 0.06, 0.08), Vector3(42.25, QUAY_HEIGHT + 0.03, -6.55), edge_material)
	box(quays, Vector3(112, 0.06, 0.08), Vector3(0, QUAY_HEIGHT + 0.03, 6.55), edge_material)
	box(quays, Vector3(0.08, 0.06, 41), Vector3(21.45, QUAY_HEIGHT + 0.03, -27.5), edge_material)
	box(quays, Vector3(0.08, 0.06, 41), Vector3(32.55, QUAY_HEIGHT + 0.03, -27.5), edge_material)

	var towers := Node3D.new()
	towers.name = "Towers"
	root.add_child(towers)
	# South bank: one row, facing north across the canal
	_tower_row(towers, -60, 60, 12.5)
	# North bank: either side of the side canal
	_tower_row(towers, -60, 16.5, -12.5)
	_tower_row(towers, 37.5, 60, -12.5)
	# Along the side canal, and behind the drain
	_tower_column(towers, 16.5, -52, -12.5)
	_tower_column(towers, 37.5, -52, -12.5)
	box(towers, Vector3(34, 40, 10), Vector3(27, 20, -61), _new_building_material())
	# Each end of the main canal closes under a tower bridge, lit along its underside
	for x_end in [-64.0, 64.0]:
		box(towers, Vector3(8, 36, 32), Vector3(x_end, 18, 0), _new_building_material())
		box(towers, Vector3(0.2, 0.15, 13), Vector3(x_end - signf(x_end) * 4.05, 3.0, 0), glow_material(NEON.pink, 2.0))
	# A far skyline, taller and darker, for depth through the rain
	for i in 18:
		var h := rng.randf_range(45, 110)
		var p := Vector3(rng.randf_range(-90, 90), h / 2, rng.randf_range(-110, -75))
		box(towers, Vector3(rng.randf_range(10, 22), h, rng.randf_range(10, 22)), p, _new_building_material())
	for i in 10:
		var h := rng.randf_range(40, 80)
		var p := Vector3(rng.randf_range(-90, 90), h / 2, rng.randf_range(35, 60))
		box(towers, Vector3(rng.randf_range(10, 22), h, rng.randf_range(10, 22)), p, _new_building_material())

# A row of towers whose fronts sit on the line z = front, built away from the water
func _tower_row(parent: Node3D, x_from: float, x_to: float, front: float) -> void:
	var away := 1.0 if front > 0 else -1.0  # Which way the buildings extend, away from the canal
	var x := x_from
	while x < x_to:
		var w := minf(rng.randf_range(7, 13), x_to - x)
		if w < 3:
			break
		var d := rng.randf_range(9, 18)
		var h := rng.randf_range(12, 42)
		box(parent, Vector3(w - 0.4, h, d), Vector3(x + w / 2, h / 2, front + away * d / 2), _new_building_material())
		# Awnings: little ledges of colour on the lower floors
		if rng.randf() < 0.55:
			var awning_color: Color = NEON.values()[rng.randi() % NEON.size()]
			var ledge_z := front - away * 0.6
			box(parent, Vector3(w * 0.6, 0.15, 1.2), Vector3(x + w / 2, rng.randf_range(3.5, 5.0), ledge_z),
				flat_material(awning_color.darkened(0.6), 0.6))
			box(parent, Vector3(w * 0.6, 0.05, 0.05), Vector3(x + w / 2, 3.4, ledge_z - away * 0.6),
				glow_material(awning_color, 2.0))
		x += w

# A column of towers whose fronts sit on the line x = front, beside the side canal
func _tower_column(parent: Node3D, front: float, z_from: float, z_to: float) -> void:
	var away := 1.0 if front > 27 else -1.0
	var z := z_from
	while z < z_to:
		var d := minf(rng.randf_range(7, 12), z_to - z)
		if d < 3:
			break
		var w := rng.randf_range(9, 14)
		var h := rng.randf_range(14, 40)
		box(parent, Vector3(w, h, d - 0.4), Vector3(front + away * w / 2, h / 2, z + d / 2), _new_building_material())
		z += d

# --- Places ---

func _build_market_dock() -> void:
	var market := Node3D.new()
	market.name = "MarketDock"
	root.add_child(market)
	var wood := flat_material(Color(0.22, 0.14, 0.09), 0.9)
	# A wooden jetty out into the canal
	box(market, Vector3(10, 0.25, 3), Vector3(-44, 0.55, -5.2), wood)
	for x in [-48.5, -44.0, -39.5]:
		cylinder(market, 0.15, 2, Vector3(x, -0.3, -3.9), wood)
	# Rui's stall: counter, awning, red lanterns, steam
	var stall := Vector3(-46, QUAY_HEIGHT, -8.2)
	box(market, Vector3(4.5, 1.1, 1.2), stall + Vector3(0, 0.55, 0), flat_material(Color(0.35, 0.1, 0.08), 0.6))
	box(market, Vector3(4.5, 0.08, 1.3), stall + Vector3(0, 1.12, 0), flat_material(Color(0.5, 0.45, 0.4), 0.4))
	var awning := box(market, Vector3(5.2, 0.12, 2.6), stall + Vector3(0, 2.8, 0.4), flat_material(Color(0.55, 0.08, 0.12), 0.7))
	awning.rotation.x = -0.25
	cylinder(market, 0.06, 2.8, stall + Vector3(-2.4, 1.4, 1.2), wood)
	cylinder(market, 0.06, 2.8, stall + Vector3(2.4, 1.4, 1.2), wood)
	for x in [-1.8, 0.0, 1.8]:
		sphere(market, 0.28, stall + Vector3(x, 2.35, 1.6), glow_material(NEON.red, 2.5))
	light(market, Color(1.0, 0.55, 0.35), stall + Vector3(0, 2.0, 1.8), 3.0, 8.0)
	# Bowls and a pot on the counter
	cylinder(market, 0.4, 0.5, stall + Vector3(1.3, 1.4, 0), flat_material(Color(0.2, 0.2, 0.22), 0.3, 0.8))
	for x in [-1.5, -0.8, 0.0]:
		cylinder(market, 0.18, 0.12, stall + Vector3(x, 1.22, 0.1), flat_material(Color(0.9, 0.9, 0.85), 0.3))
	_add_steam(market, stall + Vector3(1.3, 1.7, 0))
	neon_text(market, "BAIT & NOODLES", NEON.amber, stall + Vector3(0, 4.3, -0.4), 0.0, 1.3)
	# Rui stands at the jetty end, by her stall
	locals["rui"] = _make_rui(market, Vector3(-46, 0.68, -6.2))
	# Market crates and stacked fish boxes along the quay
	for i in 6:
		var p := Vector3(rng.randf_range(-54, -38), QUAY_HEIGHT + 0.3, rng.randf_range(-9.0, -7.5))
		if absf(p.x - stall.x) < 3.0:
			continue
		box(market, Vector3(0.8, 0.6, 0.6), p, flat_material(Color(0.15, 0.3, 0.35).lerp(Color(0.4, 0.2, 0.1), rng.randf()), 0.8), rng.randf())

func _build_shrine() -> void:
	var shrine := Node3D.new()
	shrine.name = "OldShrine"
	root.add_child(shrine)
	# What's left of the shrine: a half-sunk platform and a gate frame poking out of the canal
	var stone := flat_material(Color(0.25, 0.24, 0.26), 0.9)
	box(shrine, Vector3(6, 0.4, 3.0), Vector3(-4, 0.05, -7.0), stone)
	var gate_color := flat_material(Color(0.6, 0.12, 0.1), 0.7)
	cylinder(shrine, 0.22, 4.2, Vector3(-6, 1.6, -6.2), gate_color)
	cylinder(shrine, 0.22, 4.2, Vector3(-2, 1.6, -6.2), gate_color)
	box(shrine, Vector3(5.6, 0.3, 0.5), Vector3(-4, 3.6, -6.2), gate_color)
	box(shrine, Vector3(4.6, 0.22, 0.4), Vector3(-4, 3.0, -6.2), gate_color)
	# Paper lanterns floating either side
	for x in [-7.5, -0.5]:
		var lantern := sphere(shrine, 0.3, Vector3(x, 0.25, -4.6), glow_material(Color(1.0, 0.75, 0.45), 2.0))
		lantern.scale = Vector3(1, 1.2, 1)
	light(shrine, Color(1.0, 0.7, 0.4), Vector3(-4, 1.5, -5.0), 1.5, 7.0)

func _build_storm_drain() -> void:
	var drain := Node3D.new()
	drain.name = "StormDrain"
	root.add_child(drain)
	var concrete := flat_material(Color(0.18, 0.18, 0.2), 0.95)
	var rust := flat_material(Color(0.35, 0.18, 0.1), 0.8, 0.4)
	# The outflow: a big pipe mouth in the quay wall, pouring into the canal
	var pipe := cylinder(drain, 1.5, 1.6, Vector3(23.5, 0.9, -50.2), rust, 16)
	pipe.rotation.x = PI / 2
	var mouth := cylinder(drain, 1.2, 1.7, Vector3(23.5, 0.9, -50.2), flat_material(Color(0.01, 0.01, 0.015), 1.0), 16)
	mouth.rotation.x = PI / 2
	var fall_material := StandardMaterial3D.new()
	fall_material.albedo_color = Color(0.4, 0.5, 0.6, 0.3)
	fall_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fall_material.emission_enabled = true
	fall_material.emission = Color(0.15, 0.25, 0.35)
	var fall := box(drain, Vector3(2.0, 0.15, 1.6), Vector3(23.5, 0.35, -48.9), fall_material)
	fall.rotation.x = -0.9
	_add_steam(drain, Vector3(23.5, 0.1, -48.2))
	# Hex's workshop: a doorway full of screens in the tower behind the quay
	box(drain, Vector3(3.6, 3.2, 0.3), Vector3(31, QUAY_HEIGHT + 1.6, -55.9), flat_material(Color(0.05, 0.08, 0.1), 0.5))
	for i in 6:
		var screen_color: Color = [NEON.green, NEON.cyan, NEON.violet][i % 3]
		box(drain, Vector3(0.9, 0.55, 0.1), Vector3(30.0 + (i % 3) * 1.0, QUAY_HEIGHT + 1.2 + (i / 3) * 0.75, -55.7),
			glow_material(screen_color, 1.6))
	box(drain, Vector3(2.4, 0.9, 1.0), Vector3(31, QUAY_HEIGHT + 0.45, -53.5), flat_material(Color(0.2, 0.2, 0.22), 0.5, 0.6))  # Workbench
	light(drain, NEON.green, Vector3(31, 3.0, -52.0), 2.5, 9.0)
	# Cables strung across the side canal
	for z in [-30.0, -38.0, -45.0]:
		var cable := box(drain, Vector3(11.5, 0.05, 0.05), Vector3(27, 8.0 + rng.randf(), z), flat_material(Color(0.05, 0.05, 0.05)))
		cable.rotation.z = rng.randf_range(-0.05, 0.05)
	locals["hex"] = _make_hex(drain, Vector3(31, QUAY_HEIGHT, -52.2))

func _build_signs() -> void:
	var signs := Node3D.new()
	signs.name = "Signs"
	root.add_child(signs)
	# Big vertical and horizontal signs on the towers, facing the water
	neon_text(signs, "SALTLIGHT", NEON.pink, Vector3(0, 14, -12.3), 0.0, 3.0)
	neon_text(signs, "OPEN 24H", NEON.cyan, Vector3(-24, 6.5, 12.3), PI, 1.6)
	neon_text(signs, "KARAOKE", NEON.violet, Vector3(46, 9, -12.3), 0.0, 2.0)
	neon_text(signs, "PACHI", NEON.green, Vector3(-30, 10, -12.3), 0.0, 2.0)
	neon_text(signs, "HEX // REPAIR", NEON.green, Vector3(31, 4.6, -55.8), 0.0, 1.2)
	neon_text(signs, "DRAIN 7", NEON.amber, Vector3(16.7, 7, -38), PI / 2, 1.5)
	neon_text(signs, "CLINIC", NEON.red, Vector3(-12, 7, -12.3), 0.0, 1.4)
	neon_text(signs, "CAPSULE HOTEL", NEON.cyan, Vector3(37.3, 8, -26), -PI / 2, 1.2)
	neon_text(signs, "NOODLE BAR", NEON.amber, Vector3(10, 6, 12.3), PI, 1.4)
	# Vertical tube signs: stacked letters
	_vertical_sign(signs, "RAMEN", NEON.amber, Vector3(-36, 8, -12.3))
	_vertical_sign(signs, "BAR", NEON.pink, Vector3(26, 6, 12.3))
	_vertical_sign(signs, "TATTOO", NEON.violet, Vector3(9, 9, -12.3))
	_vertical_sign(signs, "HOTEL", NEON.red, Vector3(-52, 9, -12.3))

func _vertical_sign(parent: Node3D, text: String, color: Color, top: Vector3) -> void:
	var facing := PI if top.z > 0 else 0.0
	box(parent, Vector3(1.4, text.length() * 1.15 + 0.4, 0.2), top + Vector3(0, -text.length() * 0.575 + 0.5, 0.2 if top.z < 0 else -0.2), flat_material(Color(0.03, 0.03, 0.04)))
	for i in text.length():
		var label := Label3D.new()
		label.text = text[i]
		label.font_size = 96
		label.pixel_size = 0.011
		label.outline_size = 14
		label.modulate = Color(color.r * 2.2, color.g * 2.2, color.b * 2.2)
		label.outline_modulate = Color(color.r, color.g, color.b, 0.3)
		label.shaded = false
		label.position = top + Vector3(0, -i * 1.15, 0.35 if top.z < 0 else -0.35)
		label.rotation.y = facing
		parent.add_child(label)
	sign_lights.append(light(parent, color, top + Vector3(0, -text.length() * 0.5, 1.5 if top.z < 0 else -1.5), 2.0, 9.0))

# --- Spots and locals ---

func _build_spot_markers() -> void:
	for spot in SPOTS:
		var marker := Node3D.new()
		marker.name = "Spot_" + spot
		marker.position = SPOTS[spot]
		root.add_child(marker)
		# A ring of light on the water: a fishing spot
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 1.6
		ring_mesh.outer_radius = 1.75
		ring_mesh.rings = 32
		ring_mesh.ring_segments = 4
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.material_override = glow_material(NEON.cyan, 1.5)
		ring.position.y = 0.05
		marker.add_child(ring)
		spot_markers[spot] = marker

func _make_person(parent: Node3D, pos: Vector3, coat: Color, skin: Color) -> Node3D:
	var person := Node3D.new()
	person.position = pos
	parent.add_child(person)
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.3
	var body_mi := MeshInstance3D.new()
	body_mi.mesh = body
	body_mi.material_override = flat_material(coat, 0.6)
	body_mi.position.y = 0.65
	person.add_child(body_mi)
	sphere(person, 0.24, Vector3(0, 1.5, 0), flat_material(skin, 0.7))
	return person

func _make_rui(parent: Node3D, pos: Vector3) -> Node3D:
	var rui := _make_person(parent, pos, Color(0.55, 0.15, 0.18), Color(0.85, 0.65, 0.5))
	box(rui, Vector3(0.55, 0.8, 0.05), Vector3(0, 0.6, 0.33), flat_material(Color(0.9, 0.88, 0.8), 0.8))  # Apron
	sphere(rui, 0.2, Vector3(0, 1.72, -0.08), flat_material(Color(0.75, 0.75, 0.78), 0.9))  # Bun of grey hair
	return rui

func _make_hex(parent: Node3D, pos: Vector3) -> Node3D:
	var hex := _make_person(parent, pos, Color(0.12, 0.14, 0.16), Color(0.6, 0.45, 0.35))
	hex.rotation.y = 0.0
	box(hex, Vector3(0.42, 0.08, 0.1), Vector3(0, 1.55, 0.2), glow_material(NEON.green, 3.0))  # Visor
	box(hex, Vector3(0.5, 0.25, 0.5), Vector3(0, 1.8, -0.05), flat_material(Color(0.3, 0.9, 0.6), 0.6))  # Dyed hair
	return hex

func _add_steam(parent: Node3D, pos: Vector3) -> void:
	var steam := CPUParticles3D.new()
	steam.position = pos
	steam.amount = 16
	steam.lifetime = 2.2
	steam.direction = Vector3.UP
	steam.spread = 12
	steam.initial_velocity_min = 0.4
	steam.initial_velocity_max = 0.7
	steam.gravity = Vector3(0, 0.1, 0)
	steam.scale_amount_min = 0.3
	steam.scale_amount_max = 0.7
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = m
	steam.mesh = quad
	parent.add_child(steam)

# Faint koi glows that circle the shrine at night once the story frees them
func _build_koi() -> void:
	koi_lights = Node3D.new()
	koi_lights.name = "Koi"
	koi_lights.position = SPOTS.canal
	koi_lights.visible = false
	root.add_child(koi_lights)
	for i in 3:
		var koi := sphere(koi_lights, 0.25, Vector3(cos(i * TAU / 3) * 2.5, -0.15, sin(i * TAU / 3) * 2.5),
			glow_material(Color(0.9, 0.95, 1.0), 2.5))
		koi.scale = Vector3(1, 0.4, 2.2)
