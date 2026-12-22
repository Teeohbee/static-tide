class_name WardBuilder
extends RefCounted
# Builds the Saltlight Ward: canals, wet quays, detailed towers, neon, the stalls and the locals. The towers,
# street furniture and materials come from the look-dev kit through DistrictKit; the places that matter to the
# story (Rui's stall, the shrine, the storm drain) are built here.
#
# Layout (metres, water at y = 0, north is -z):
#   the main canal runs east-west, x -58..90, z -9..9, from the Market Dock out through the Floodgate
#   a side canal runs north from it, x 20..34, z -48..-9, to the storm drain
#   the Washline Cut runs south from it, x -26..-12, into the Arcade Basin, x -40..2, z 56..84
#   the seawall stands at x 84..92; past the Floodgate the estuary opens east toward Upper Halcyon
#   the Market Dock is at the west end, the old shrine mid-canal, the Storm Drain at the side canal's head
# OuterWard builds the cut, the basin, the Floodgate and the estuary.

const CANAL_HALF := 9.0  # The main canal is 18 m wide
const FRONT := CANAL_HALF + 6.0  # Where the building fronts stand, behind a 6 m quay
const SIDE := Vector2(20.0, 34.0)  # The side canal's west and east walls
const CUT := Vector2(-26.0, -12.0)  # The Washline Cut's west and east walls
const BASIN := Rect2(-40, 56, 42, 28)
const SEAWALL_X := 84.0
const ESTUARY := Rect2(88, -100, 142, 180)

# The side canal's rect runs on into the main canal: each rect is shrunk by the barge's margin on its own, so
# a side canal that stopped at the main canal's edge left a strip at the junction that was in neither
const WATER_RECTS := [
	Rect2(-58, -CANAL_HALF, SEAWALL_X + 8.0 + 58.0, CANAL_HALF * 2.0),
	Rect2(SIDE.x, -48, SIDE.y - SIDE.x, 48),
	Rect2(CUT.x, 0, CUT.y - CUT.x, BASIN.position.y + 4.0),
	BASIN,
	ESTUARY,
]
# Boats and buoys on the water: [position, Kenney model, turn, scale, how close the barge's centre can come]
const MOORED := [
	[Vector3(50, -0.15, 7.6), "boat-row-small", PI * 0.5 + 0.06, 0.85, 2.4],
	[Vector3(56, -0.15, -7.5), "boat-fishing-small", -PI * 0.5, 0.9, 2.8],
	[Vector3(-55, -0.15, 7.5), "boat-row-large", PI * 0.5 - 0.05, 0.85, 2.5],
	[Vector3(46, -0.1, -7.9), "buoy", 0.0, 0.6, 1.4],
	[Vector3(33.1, -0.1, -20), "buoy", 0.0, 0.6, 1.4],
	# Houseboats along the west wall of the Washline Cut
	[Vector3(-23.6, -0.1, 22), "boat-house-a", 0.0, 1.3, 3.0],
	[Vector3(-23.6, -0.1, 33), "boat-house-c", PI, 1.3, 3.0],
	[Vector3(-23.6, -0.1, 44), "boat-house-b", 0.0, 1.3, 3.0],
	# Out on the estuary: a tug at the breakwater, channel buoys
	[Vector3(196, -0.15, 70), "boat-tug-a", PI * 0.5, 1.0, 4.0],
	[Vector3(120, -0.1, -40), "buoy-flag", 0.0, 0.9, 1.6],
	[Vector3(126, -0.1, 34), "buoy-flag", 0.0, 0.9, 1.6],
	[Vector3(184, -0.1, -10), "buoy", 0.0, 0.9, 1.6],
	[Vector3(-36, -0.15, 7.5), "boat-row-large", PI * 0.5 + 0.08, 0.85, 2.5],
]
# Other things in the water the barge can't pass through: [position, radius]
const OBSTACLES := [
	[Vector3(156, 0, -26), 3.2],  # The estuary light on its caisson
]
const SPOTS := {
	"canal": Vector3(-4, 0, -4.0),
	"market": Vector3(-42, 0, -3),
	"drain": Vector3(27, 0, -41),
	"arcade": Vector3(-19, 0, 73),
	"floodgate": Vector3(78, 0, -2),
	"estuary": Vector3(150, 0, -20),
}
# What marks each spot (SpotLandmarks): off to one side of the way in, where the barge's cabin doesn't hide it
const LANDMARKS := {
	"canal": Vector3(-4, 0, -7.9),
	"market": Vector3(-42, 0, -6.3),
	"drain": Vector3(24.0, 0, -43.8),
	"arcade": Vector3(-23.3, 0, 76.0),
	"floodgate": Vector3(88, 0, -7.0),
	"estuary": Vector3(154.7, 0, -17.6),
}
# The ones standing in open water stop the barge. Those by the main canal's wall don't, like the posts and Rui's jetty
# there: the barge slides along walls but not round posts, so one in the lane would hold it for minutes.
const LANDMARK_OBSTACLES := [
	[LANDMARKS.drain, 0.1],
	[Vector3(22.9, 0, -43.8), 0.8],  # The trash rack, out from the wall
	[Vector3(21.2, 0, -43.8), 0.8],
	[LANDMARKS.arcade, 0.7],
	[LANDMARKS.estuary, 1.0],
]
const LOCALS := {
	"rui": Vector3(-46, 0, -8.0),
	"hex": Vector3(31, 0, -52.2),
}
# The larger parts of the map, named on the HUD as you sail into them
const REGION_NAMES := {"saltlight": "Saltlight Ward", "washline": "Washline Cut", "floodgate": "The Floodgate",
	"halcyon": "Halcyon Estuary"}
const FLOODGATE_APPROACH := 24.0  # The last stretch of the main canal before the seawall, under the TIDEWARDEN sign
const BARGE_START := Vector3(10, 0, 1.5)
const QUAY_HEIGHT := 0.7
# Where the barge ties up so the fisher can step ashore: where the barge sits, which way it faces, and where the
# gangplank lands on the quay
const DOCKS := {
	"jetty": {"name": "Market Jetty", "barge": Vector3(-36.5, 0, -5.7), "heading": PI / 2, "step": Vector3(-40.0, QUAY_HEIGHT, -7.2)},
	"home": {"name": "Home Mooring", "barge": Vector3(10, 0, 7.1), "heading": PI / 2, "step": Vector3(10, QUAY_HEIGHT, 10.1)},
	"drain": {"name": "Drain Steps", "barge": Vector3(27, 0, -45.8), "heading": 0.0, "step": Vector3(27, QUAY_HEIGHT, -51.2)},
}
const RUI_DOOR := Vector3(-42.4, QUAY_HEIGHT, -FRONT + 0.2)  # The door into Rui's shop, beside her stall, facing the canal
# Locals out on the quays who'll stop for a word: [where they stand, which way they face, how they stand]
const PASSERSBY := {
	"courier": [Vector3(-31, QUAY_HEIGHT, -FRONT + 1.9), PI, DistrictKit.Pose.STAND],
	"watcher": [Vector3(14, QUAY_HEIGHT, -CANAL_HALF - 0.75), PI, DistrictKit.Pose.LEAN],
	"bo": [Vector3(5, QUAY_HEIGHT, CANAL_HALF + 0.75), 0.0, DistrictKit.Pose.LEAN],
	"yuki": [Vector3(-10.4, QUAY_HEIGHT, CANAL_HALF + 0.75), 0.0, DistrictKit.Pose.LEAN],  # At the mouth of the Washline Cut (job 1)
}
# The walkable quays, for the fisher on foot: x, z, width, depth. They stop at the railings and the facades.
const WALK_DEPTH := FRONT - CANAL_HALF - 0.75  # A quay less the railing at the water and the step at the facades
const WALK_AREAS := [
	Rect2(-58, -FRONT + 0.4, SIDE.x - 0.35 + 58, WALK_DEPTH),  # North bank, west of the side canal
	Rect2(SIDE.y + 0.35, -FRONT + 0.4, SEAWALL_X - 0.5 - SIDE.y - 0.35, WALK_DEPTH),  # North bank, east
	Rect2(SIDE.x - 4.65, -50.6, 4.3, 50.6 - FRONT + 0.4 + WALK_DEPTH),  # Side canal, west
	Rect2(SIDE.y + 0.35, -50.6, 4.3, 50.6 - FRONT + 0.4 + WALK_DEPTH),  # Side canal, east
	Rect2(SIDE.x - 4.65, -55.6, SIDE.y - SIDE.x + 9.3, 5.2),  # The quay behind the storm drain, by Hex's
	Rect2(-58, CANAL_HALF + 0.35, CUT.x - 0.35 + 58, WALK_DEPTH),  # South bank, west of the Washline Cut
	Rect2(CUT.y + 0.35, CANAL_HALF + 0.35, SEAWALL_X - 0.5 - CUT.y - 0.35, WALK_DEPTH),  # South bank, east
	Rect2(-50, -CANAL_HALF - 0.7, 13, 0.8),  # The gap in the railing onto Rui's jetty
	Rect2(-48.9, -CANAL_HALF - 0.2, 9.8, 2.9),  # The jetty
]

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
var kit: DistrictKit
var building_material: ShaderMaterial
var window_materials: Array[ShaderMaterial] = []
var sign_lights: Array[Light3D] = []
var markers: SpotMarkers
var spot_markers: Dictionary = {}  # Spot -> its landmark and outline
var locals: Dictionary = {}
var koi_lights: Node3D
var outer: OuterWard
var walk_map: WalkMap  # The quays, for walking
var shop: RuiShop

func _init(p_root: Node3D) -> void:
	root = p_root
	rng.seed = 2077
	kit = DistrictKit.new(2077)

func build() -> void:
	walk_map = WalkMap.new(QUAY_HEIGHT)
	for r: Rect2 in WALK_AREAS:
		walk_map.add_area(r)
	_build_water()
	_build_quays_and_towers()
	_build_market_dock()
	_build_shrine()
	_build_storm_drain()
	_build_signs()
	_build_screens_and_holograms()
	_build_sound_emitters()
	_build_spot_markers()
	_build_koi()
	_build_rui_door()
	shop = RuiShop.new()
	shop.build(self)
	_build_passersby()
	_build_crowd()
	_build_canal_life()
	outer = OuterWard.new(self)
	outer.build()
	_build_reflection_probes()
	kit.commit(root)
	sign_lights.append_array(kit.lights)

static func in_water(p: Vector3, margin := 1.6) -> bool:
	for o: Array in LANDMARK_OBSTACLES:
		if Vector2(p.x, p.z).distance_to(Vector2(o[0].x, o[0].z)) < o[1] + margin:
			return false
	return in_channel(p, margin)

# The water as the map lays it out, before the landmarks: what drifts on it is placed by this
static func in_channel(p: Vector3, margin := 1.6) -> bool:
	for m: Array in MOORED:
		var c: Vector3 = m[0]
		if Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) < m[4] + margin - 1.6:
			return false
	for o: Array in OBSTACLES:
		var c: Vector3 = o[0]
		if Vector2(p.x, p.z).distance_to(Vector2(c.x, c.z)) < o[1] + margin:
			return false
	for rect: Rect2 in WATER_RECTS:
		var inner := rect.grow(-margin)
		if inner.has_point(Vector2(p.x, p.z)):
			return true
	return false

# Which part of the map a point on the water is in
static func region_at(p: Vector3) -> String:
	if p.x > SEAWALL_X + 2.0:
		return "halcyon"
	if p.x > SEAWALL_X - FLOODGATE_APPROACH:
		return "floodgate"
	if p.z > CANAL_HALF + 1.0 and p.x > BASIN.position.x and p.x < BASIN.end.x:
		return "washline"
	return "saltlight"

# --- Helpers ---

static func flat_material(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

# How bright an emissive thing glows, in four steps, so the night has a hierarchy: a lit surface, a small light,
# a street sign, and the few landmark signs the eye should find first
const EMISSION_FILL := 0.6  # Lit surfaces: a doorway, a shop window, a lit shelf
const EMISSION_ACCENT := 1.5  # Small lights: screens, lanterns, the mooring rings
const EMISSION_SIGN := 3.0  # Street neon and the float and rod lights
const EMISSION_HERO := 6.0  # Landmarks you steer by, and the far skyline

static func glow_material(color: Color, energy := EMISSION_SIGN) -> StandardMaterial3D:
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

# A neon sign from the look-dev kit: tube letters on a backboard with a frame and a light that spills into the
# rain. Text faces +Z before rot_y.
func neon_text(parent: Node3D, text: String, color: Color, pos: Vector3, rot_y: float, size := 1.0, frame := Color(0, 0, 0, 0), flicker := 1,
		energy := EMISSION_SIGN) -> NeonSign:
	var sign := NeonSign.new()
	sign.glow_energy = energy
	sign.text = text
	sign.color = color
	sign.frame_color = frame if frame.a > 0.0 else color
	sign.show_frame = frame.a > 0.0
	sign.font_size = int(48 * size)
	sign.flicker = flicker
	sign.flicker_seed = rng.randi_range(0, 100)
	sign.position = pos
	sign.rotation.y = rot_y
	parent.add_child(sign)
	return sign

# --- Water ---

func _build_water() -> void:
	var plane := PlaneMesh.new()
	# Out to the far shore of the estuary, under the Upper Halcyon skyline
	plane.size = Vector2(520, 440)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = plane
	water.material_override = kit.water
	water.position = Vector3(160, 0, -10)
	root.add_child(water)

# Reflection probes give the canal something to reflect where screen-space reflections run out
var reflection_probes: Array[ReflectionProbe] = []

func _build_reflection_probes() -> void:
	for spec: Array in [[Vector3(150, 26, 30), Vector3(13, 8, 0)], [Vector3(28, 26, 50), Vector3(27, 8, -30)],
			[Vector3(28, 26, 50), Vector3(-19, 8, 34)], [Vector3(54, 26, 40), Vector3(-19, 8, 72)],
			[Vector3(150, 40, 190), Vector3(160, 12, -10)]]:
		var probe := ReflectionProbe.new()
		probe.size = spec[0]
		probe.position = spec[1]
		probe.box_projection = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		root.add_child(probe)
		reflection_probes.append(probe)

# --- Quays and towers ---

# The frame DistrictKit builds a tower in: facade centred at pos, local +Z along normal (toward the water)
static func facade_frame(pos: Vector3, normal: Vector3) -> Transform3D:
	var x := Vector3.UP.cross(normal).normalized()
	return Transform3D(Basis(x, Vector3.UP, normal), pos)

func _build_quays_and_towers() -> void:
	var quays := Node3D.new()
	quays.name = "Quays"
	root.add_child(quays)
	var f := FRONT
	var c := CANAL_HALF
	# Quays: wet paving along each bank, a concrete kerb at the water, railings, lamps and mooring posts.
	# [corner, size]; none overlap, so no two paving tops fight
	var strips := [
		[Vector3(-60, 0, -f), Vector3(SIDE.x + 60, 0, f - c)],  # north bank, west of the side canal
		[Vector3(SIDE.y, 0, -f), Vector3(SEAWALL_X - SIDE.y, 0, f - c)],  # north bank, east of the side canal
		[Vector3(-60, 0, c), Vector3(CUT.x + 60, 0, f - c)],  # south bank, west of the cut
		[Vector3(CUT.y, 0, c), Vector3(SEAWALL_X - CUT.y, 0, f - c)],  # south bank, east of the cut
		[Vector3(SIDE.x - 5, 0, -52), Vector3(5, 0, 52 - f)],  # side canal, west
		[Vector3(SIDE.y, 0, -52), Vector3(5, 0, 52 - f)],  # side canal, east
		[Vector3(SIDE.x - 5, 0, -56), Vector3(SIDE.y - SIDE.x + 10, 0, 4)],  # behind the storm drain
		[Vector3(SIDE.x, 0, -52), Vector3(SIDE.y - SIDE.x, 0, 1.5)],  # the drain's head wall
	]
	strips.append_array(OuterWard.quay_strips())
	for s: Array in strips:
		var start: Vector3 = s[0]
		var size: Vector3 = s[1]
		var q := MeshInstance3D.new()
		q.mesh = ProcMesh.rounded_box(Vector3(size.x, QUAY_HEIGHT + 3.0, size.z), 0.06)
		q.material_override = kit.pavers
		q.position = start + Vector3(size.x / 2, (QUAY_HEIGHT - 3.0) / 2.0, size.z / 2)
		quays.add_child(q)
	var y := QUAY_HEIGHT
	# Water edges: [from, to, direction out over the water], from and to in increasing x or z
	var edges := [
		[Vector3(-58, y, -c), Vector3(SIDE.x, y, -c), Vector3(0, 0, 1)],
		[Vector3(SIDE.y, y, -c), Vector3(SEAWALL_X, y, -c), Vector3(0, 0, 1)],
		[Vector3(-58, y, c), Vector3(CUT.x, y, c), Vector3(0, 0, -1)],
		[Vector3(CUT.y, y, c), Vector3(SEAWALL_X, y, c), Vector3(0, 0, -1)],
		[Vector3(SIDE.x, y, -50.5), Vector3(SIDE.x, y, -c), Vector3(1, 0, 0)],
		[Vector3(SIDE.y, y, -50.5), Vector3(SIDE.y, y, -c), Vector3(-1, 0, 0)],
	]
	edges.append_array(OuterWard.edges(y))
	for e: Array in edges:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var out: Vector3 = e[2]
		kit.kerb_line(a - out * 0.2, b - out * 0.2)
		# Railings, broken where boats tie up: Rui's jetty and the shrine steps
		var gaps := [Vector2(-50, -37), Vector2(-8, 0)] if out == Vector3(0, 0, 1) and a.z == -c else []
		if out == Vector3(0, 0, -1) and a.z == c:
			gaps = [Vector2(8.6, 11.4)]  # The home mooring's gangplank
		_railing_with_gaps(a - out * 0.35, b - out * 0.35, gaps)
		var length := a.distance_to(b)
		var d := 4.0
		while d < length - 2.0:
			var p := a.lerp(b, d / length) - out * 0.6
			if not _in_gaps(p, gaps):
				kit.lamp(quays, p, out)
				walk_map.add_circle(Vector2(p.x, p.z), 0.25)
			d += 14.0
		d = rng.randf_range(3.0, 8.0)
		while d < length:
			if not _in_gaps(a.lerp(b, d / length), gaps):
				kit.mooring_post(a.lerp(b, d / length) + out * 0.3 + Vector3(0, -0.9, 0))
			d += rng.randf_range(9.0, 16.0)
	var towers := Node3D.new()
	towers.name = "Towers"
	root.add_child(towers)
	_tower_row(towers, -60, CUT.x - 6.0, f)
	_tower_row(towers, CUT.y + 6.0, SEAWALL_X, f)
	_tower_row(towers, -60, SIDE.x - 5.0, -f)
	_tower_row(towers, SIDE.y + 5.0, SEAWALL_X, -f)
	_tower_column(towers, SIDE.x - 5.0, -52, -f, Vector3(1, 0, 0))
	_tower_column(towers, SIDE.y + 5.0, -52, -f, Vector3(-1, 0, 0))
	# Behind the drain and at the west end of the main canal; the east end opens through the Floodgate
	kit.building(towers, facade_frame(Vector3(27, y, -56), Vector3(0, 0, 1)), SIDE.y - SIDE.x + 10, 30, 10, true, false)
	kit.building(towers, facade_frame(Vector3(-60, y, 0), Vector3(1, 0, 0)), c * 2 + 8, 34, 10, false)
	# A far skyline for depth through the rain: north of the ward, and south beyond the Arcade Basin
	for i in 18:
		var h := rng.randf_range(45, 110)
		var p := Vector3(rng.randf_range(-90, 70), 0, rng.randf_range(-100, -72))
		kit.building(towers, facade_frame(p, Vector3(0, 0, 1)), rng.randf_range(10, 22), h, rng.randf_range(10, 22), false)
	for i in 12:
		var h := rng.randf_range(40, 80)
		var p := Vector3(rng.randf_range(-100, 70), 0, rng.randf_range(108, 130))
		kit.building(towers, facade_frame(p, Vector3(0, 0, -1)), rng.randf_range(10, 22), h, rng.randf_range(10, 22), false)
	# Cables strung across the canals, some with lanterns
	var x := -56.0
	while x < SEAWALL_X - 3.0:
		var y1 := rng.randf_range(10.5, 15.0)  # Clear of the camera, which rides about 7 m up
		if x < CUT.x - 1.0 or x > CUT.y + 1.0:
			kit.cable(towers, Vector3(x, y1, -f + 0.2), Vector3(x + rng.randf_range(-2.0, 2.0), y1 + rng.randf_range(-1.5, 1.5), f - 0.2))
		x += rng.randf_range(4.0, 9.0)
	var z := -48.0
	while z < -f - 2.0:
		var y1 := rng.randf_range(10.5, 14.0)
		kit.cable(towers, Vector3(SIDE.x - 4.8, y1, z), Vector3(SIDE.y + 4.8, y1 + rng.randf_range(-1.5, 1.5), z + rng.randf_range(-2.0, 2.0)))
		z += rng.randf_range(4.0, 8.0)

func _in_gaps(p: Vector3, gaps: Array) -> bool:
	for g: Vector2 in gaps:
		if p.x > g.x and p.x < g.y:
			return true
	return false

func _railing_with_gaps(a: Vector3, b: Vector3, gaps: Array) -> void:
	if not is_equal_approx(a.z, b.z):
		kit.railing(a, b)
		return
	var cuts := [a]
	for g: Vector2 in gaps:
		if g.x > a.x and g.y < b.x:
			cuts.append(Vector3(g.x, a.y, a.z))
			cuts.append(Vector3(g.y, a.y, a.z))
	cuts.append(b)
	for i in range(0, cuts.size(), 2):
		kit.railing(cuts[i], cuts[i + 1])

# A row of street-front buildings whose fronts sit on the line z = front, facing the water: Kenney shop blocks
# dressed with neon and clutter, a bevelled concrete tower to fill any gap at the end, and a second row of tall
# Kenney towers set back behind them
func _tower_row(parent: Node3D, x_from: float, x_to: float, front: float) -> void:
	var normal := Vector3(0, 0, -signf(front))
	_street_front(parent, Vector3(x_from, QUAY_HEIGHT, front), Vector3(1, 0, 0), x_to - x_from, normal)

# A column of them whose fronts sit on the line x = front, beside the side canal
func _tower_column(parent: Node3D, front: float, z_from: float, z_to: float, normal: Vector3) -> void:
	_street_front(parent, Vector3(front, QUAY_HEIGHT, z_from), Vector3(0, 0, 1), z_to - z_from, normal)

func _street_front(parent: Node3D, start: Vector3, along: Vector3, length: float, normal: Vector3) -> void:
	var d := 0.0
	while d < length:
		var model: String = kit.pick(DistrictKit.K_NEAR)
		var w := kit.kenney_width(model)
		if d + w > length:
			var rest := length - d
			if rest >= 3.0:
				kit.building(parent, facade_frame(start + along * (d + rest / 2), normal), rest - 0.2, rng.randf_range(12, 26), rng.randf_range(7, 12), true)
			break
		kit.kenney_building(parent, facade_frame(start + along * (d + w / 2), normal), model, 0.0)
		d += w + (rng.randf_range(0.3, 1.2) if rng.randf() < 0.3 else 0.1)
	d = rng.randf_range(0.0, 6.0)
	while d < length - 6.0:  # Kept clear of the end, where the next canal may open
		var w := kit.kenney_tower(parent, facade_frame(start + along * d, normal), 0.0, rng.randf_range(16.0, 22.0))
		d += w + rng.randf_range(2.0, 8.0)

# --- Places ---

func _build_market_dock() -> void:
	var market := Node3D.new()
	market.name = "MarketDock"
	root.add_child(market)
	var wood := flat_material(Color(0.22, 0.14, 0.09), 0.9)
	# A wooden jetty out into the canal
	box(market, Vector3(10, 0.25, 3), Vector3(-44, 0.55, -7.7), wood)
	for x: float in [-48.5, -44.0, -39.5]:
		cylinder(market, 0.15, 2, Vector3(x, -0.3, -6.4), wood)
	# Rui's stall: counter, awning, red lanterns, steam
	var stall := Vector3(-46, QUAY_HEIGHT, -10.7)
	box(market, Vector3(4.5, 1.1, 1.2), stall + Vector3(0, 0.55, 0), flat_material(Color(0.35, 0.1, 0.08), 0.6))
	walk_map.add_block(Rect2(stall.x - 2.25, stall.z - 0.6, 4.5, 1.2))
	for x: float in [-2.4, 2.4]:
		walk_map.add_circle(Vector2(stall.x + x, stall.z + 1.2), 0.1)
	box(market, Vector3(4.5, 0.08, 1.3), stall + Vector3(0, 1.12, 0), flat_material(Color(0.5, 0.45, 0.4), 0.4))
	var awning := box(market, Vector3(5.2, 0.12, 2.6), stall + Vector3(0, 2.8, 0.4), flat_material(Color(0.55, 0.08, 0.12), 0.7))
	awning.rotation.x = -0.25
	cylinder(market, 0.06, 2.8, stall + Vector3(-2.4, 1.4, 1.2), wood)
	cylinder(market, 0.06, 2.8, stall + Vector3(2.4, 1.4, 1.2), wood)
	for x: float in [-1.8, 0.0, 1.8]:
		sphere(market, 0.28, stall + Vector3(x, 2.35, 1.6), glow_material(NEON.red, EMISSION_SIGN))
	light(market, Color(1.0, 0.55, 0.35), stall + Vector3(0, 2.0, 1.8), 3.0, 8.0)
	# Bowls and a pot on the counter
	cylinder(market, 0.4, 0.5, stall + Vector3(1.3, 1.4, 0), flat_material(Color(0.2, 0.2, 0.22), 0.3, 0.8))
	for x: float in [-1.5, -0.8, 0.0]:
		cylinder(market, 0.18, 0.12, stall + Vector3(x, 1.22, 0.1), flat_material(Color(0.9, 0.9, 0.85), 0.3))
	kit.steam(market, stall + Vector3(1.3, 1.7, 0), 0.5)  # Off the noodle pot, sized like the one in her shop
	neon_text(market, "BAIT & NOODLES", NEON.amber, stall + Vector3(0, 4.3, -0.4), 0.0, 1.3, Color(0, 0, 0, 0), 1, EMISSION_HERO)
	# Rui stands at the jetty end, by her stall
	locals["rui"] = _make_rui(market, Vector3(-46, 0.68, -8.7))
	walk_map.add_circle(Vector2(-46, -8.7), 0.4)
	# Market crates and stacked fish boxes along the quay
	for i in 6:
		var p := Vector3(rng.randf_range(-54, -38), QUAY_HEIGHT + 0.3, rng.randf_range(-11.5, -10.0))
		if absf(p.x - stall.x) < 3.0 or absf(p.x - RUI_DOOR.x) < 1.6:
			continue
		box(market, Vector3(0.8, 0.6, 0.6), p, flat_material(Color(0.15, 0.3, 0.35).lerp(Color(0.4, 0.2, 0.1), rng.randf()), 0.8), rng.randf())
		walk_map.add_circle(Vector2(p.x, p.z), 0.5)

# A hologram over each district's landmark, and advert screens up the canal's building fronts
func _build_screens_and_holograms() -> void:
	var holos := Node3D.new()
	holos.name = "Holograms"
	root.add_child(holos)
	for spec: Array in [
		["KoiHologram", Hologram.koi(), NEON.pink, Vector3(-4, 7.5, -9.5), 1.0],
		["NoodleHologram", Hologram.noodle_bowl(), NEON.amber, LOCALS.rui + Vector3(0, 8.0, 0), 1.2],
		["TidewardenHologram", Hologram.tide_mark(), NEON.red, Vector3(SEAWALL_X - 2.0, OuterWard.SEAWALL_TOP + 13.0, 0), 1.6],  # Clear above the TIDEWARDEN sign
	]:
		var h := Hologram.make(spec[1], spec[2])
		h.name = spec[0]
		h.position = spec[3]
		h.scale = Vector3.ONE * spec[4]
		holos.add_child(h)
	var screens := Node3D.new()
	screens.name = "WallScreens"
	root.add_child(screens)
	# [x, which bank (-1 north, 1 south), height]
	# Clear of the hand-placed signs in _build_signs
	for spec: Array in [[-40.0, -1, 10.5], [-6.0, -1, 12.0], [56.0, -1, 9.5], [12.0, 1, 11.0], [58.0, 1, 10.0]]:
		var bank: float = spec[1]
		var screen := AdvertScreen.make(Vector2(3.2, 1.9), screens.get_child_count() + 11, NEON.values()[screens.get_child_count() % NEON.size()],
			NEON.values()[(screens.get_child_count() + 2) % NEON.size()])
		screen.position = Vector3(spec[0], spec[2], bank * (FRONT - 0.36))
		screen.rotation.y = 0.0 if bank < 0 else PI
		screens.add_child(screen)
		# Its housing, back to the wall
		box(screens, Vector3(3.5, 2.2, 0.5), Vector3(spec[0], spec[2], bank * (FRONT - 0.1)), flat_material(Color(0.04, 0.04, 0.05), 0.5))

const BUZZING_SIGNS := ["SALTLIGHT", "KARAOKE", "PACHI", "CLINIC", "SEAWALL", "NOODLE BAR", "OPEN 24H"]

func _build_sound_emitters() -> void:
	var sounds := Node3D.new()
	sounds.name = "Sounds"
	root.add_child(sounds)
	for sign: NeonSign in root.find_children("*", "NeonSign", true, false):
		if sign.text in BUZZING_SIGNS:
			sign.add_child(SoundEmitters.make("neon", Vector3(0, 0, 0.3)))
	sounds.add_child(SoundEmitters.make("sizzle", LOCALS.rui + Vector3(0, 1.5, 0)))
	sounds.add_child(SoundEmitters.make("arcade", SPOTS.arcade + Vector3(0, 2.0, 4.0)))
	sounds.add_child(SoundEmitters.make("roar", Vector3(23.5, 0.9, -50.2)))
	sounds.add_child(SoundEmitters.make("gulls", SPOTS.estuary + Vector3(0, 8.0, 0)))
	sounds.add_child(SoundEmitters.make("city", Vector3(320, 30, -20)))

func _build_shrine() -> void:
	var shrine := Node3D.new()
	shrine.name = "OldShrine"
	root.add_child(shrine)
	# What's left of the shrine: a half-sunk platform and a gate frame poking out of the canal
	var stone := flat_material(Color(0.25, 0.24, 0.26), 0.9)
	box(shrine, Vector3(6, 0.4, 3.0), Vector3(-4, 0.05, -9.5), stone)
	var gate_color := flat_material(Color(0.6, 0.12, 0.1), 0.7)
	cylinder(shrine, 0.22, 4.2, Vector3(-6, 1.6, -8.7), gate_color)
	cylinder(shrine, 0.22, 4.2, Vector3(-2, 1.6, -8.7), gate_color)
	box(shrine, Vector3(5.6, 0.3, 0.5), Vector3(-4, 3.6, -8.7), gate_color)
	box(shrine, Vector3(4.6, 0.22, 0.4), Vector3(-4, 3.0, -8.7), gate_color)
	# Paper lanterns floating either side
	for x: float in [-7.5, -0.5]:
		kit.candle_lantern(Vector3(x, 0.03, -7.1), 0.4 * signf(x + 4.0), 2.2)
	light(shrine, Color(1.0, 0.7, 0.4), Vector3(-4, 1.5, -7.5), 1.5, 7.0).light_specular = 0.0  # Its glint on the water read as a loose ball of light

func _build_storm_drain() -> void:
	var drain := Node3D.new()
	drain.name = "StormDrain"
	root.add_child(drain)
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
	kit.steam(drain, Vector3(23.5, 0.1, -48.2), 1.0)  # Sized like the ward's vents
	# Hex's workshop: a doorway full of screens in the tower behind the quay
	box(drain, Vector3(3.6, 3.2, 0.3), Vector3(31, QUAY_HEIGHT + 1.6, -55.9), flat_material(Color(0.05, 0.08, 0.1), 0.5))
	for i in 6:
		var screen_color: Color = [NEON.green, NEON.cyan, NEON.violet][i % 3]
		@warning_ignore("integer_division")
		box(drain, Vector3(0.9, 0.55, 0.1), Vector3(30.0 + (i % 3) * 1.0, QUAY_HEIGHT + 1.2 + (i / 3) * 0.75, -55.7),
			glow_material(screen_color, EMISSION_ACCENT))
	box(drain, Vector3(2.4, 0.9, 1.0), Vector3(31, QUAY_HEIGHT + 0.45, -53.5), flat_material(Color(0.2, 0.2, 0.22), 0.5, 0.6))  # Workbench
	walk_map.add_block(Rect2(29.8, -54.0, 2.4, 1.0))
	walk_map.add_block(Rect2(22.0, -51.2, 3.0, 0.8))  # The pipe mouth
	walk_map.add_circle(Vector2(31, -52.2), 0.4)
	light(drain, NEON.green, Vector3(31, 3.0, -52.0), 2.5, 9.0)
	locals["hex"] = _make_hex(drain, Vector3(31, QUAY_HEIGHT, -52.2))

func _build_signs() -> void:
	var signs := Node3D.new()
	signs.name = "Signs"
	root.add_child(signs)
	# Big signs on the towers, facing the water. Facades sit at z = -FRONT / FRONT, x = SIDE.x - 5 / SIDE.y + 5.
	var n := -FRONT + 0.8
	var s := FRONT - 0.8
	neon_text(signs, "SALTLIGHT", NEON.pink, Vector3(2, 15, n), 0.0, 2.6, NEON.cyan, 1, EMISSION_HERO)
	neon_text(signs, "OPEN 24H", NEON.cyan, Vector3(-44, 6.5, s), PI, 1.3)
	neon_text(signs, "KARAOKE", NEON.violet, Vector3(46, 9, n), 0.0, 1.6, NEON.pink)
	neon_text(signs, "PACHI", NEON.green, Vector3(-30, 10, n), 0.0, 1.6, NEON.violet, 2)
	neon_text(signs, "HEX // REPAIR", NEON.green, Vector3(31, 4.8, -55.3), 0.0, 1.0, Color(0, 0, 0, 0), 1, EMISSION_HERO)
	neon_text(signs, "DRAIN 7", NEON.amber, Vector3(SIDE.x - 4.2, 7, -38), PI / 2, 1.3)
	neon_text(signs, "CLINIC", NEON.red, Vector3(-12, 7, n), 0.0, 1.2, NEON.red, 2)
	neon_text(signs, "CAPSULE HOTEL", NEON.cyan, Vector3(SIDE.y + 4.2, 8, -26), -PI / 2, 1.0)
	neon_text(signs, "NOODLE BAR", NEON.amber, Vector3(10, 6, s), PI, 1.2, NEON.pink)
	neon_text(signs, "SEAWALL", NEON.amber, Vector3(70, 11, n), 0.0, 1.4, NEON.red, 2)
	# Projecting blade signs, stacked letters, on brackets off the wall
	for spec: Array in [["R\nA\nM\nE\nN", NEON.amber, Vector3(-36, 8, n + 0.5), 0.0], ["B\nA\nR", NEON.pink, Vector3(26, 6.5, s - 0.5), PI],
			["T\nA\nT\nT\nO\nO", NEON.violet, Vector3(9, 9, n + 0.5), 0.0], ["H\nO\nT\nE\nL", NEON.red, Vector3(-52, 9, n + 0.5), 0.0],
			["S\nO\nB\nA", NEON.cyan, Vector3(62, 7.5, s - 0.5), PI]]:
		neon_text(signs, spec[0], spec[1], spec[2], spec[3], 1.3, NEON.cyan)

# --- Spots and locals ---

func _build_spot_markers() -> void:
	markers = SpotMarkers.new()
	markers.name = "SpotMarkers"
	root.add_child(markers)
	markers.build(kit)
	spot_markers = markers.by_spot

# The named locals are FigureKit figures, turned to face the canal (+Z)
func _place_figure(parent: Node3D, pos: Vector3, spec: Dictionary) -> Node3D:
	var figure := FigureKit.make(spec)
	figure.position = pos
	figure.rotation.y = PI
	parent.add_child(figure)
	return figure

# Auntie Rui: squat, grey bun, glasses, oxblood coat and a broad noodle-stall apron, arms folded while she sizes up your catch
const RUI_SPEC := {
	"pose": FigureKit.Pose.ARMS_CROSSED, "archetype": "squat", "height": 1.0, "build": 1.0,
	"skin": Color(0.72, 0.54, 0.42), "coat": Color(0.42, 0.1, 0.12), "coat_len": 0.55,
	"trousers": Color(0.08, 0.06, 0.06), "hair": Color(0.7, 0.7, 0.72), "hair_style": "bun",
	"apron": Color(0.82, 0.8, 0.72), "scarf": Color(0.5, 0.36, 0.08), "eyes": "glasses", "head": "rui",
}

# Hex: tall, short tech jacket with the collar up, a green fin of hair and a glowing visor
const HEX_SPEC := {
	"pose": FigureKit.Pose.STAND, "archetype": "tall", "height": 1.0, "build": 0.92,
	"skin": Color(0.5, 0.36, 0.28), "coat": Color(0.1, 0.12, 0.14), "coat_len": 0.0, "collar": true,
	"trousers": Color(0.05, 0.06, 0.07), "hair": Color(0.25, 0.85, 0.5), "hair_style": "fin",
	"eyes": "visor", "eye_color": Color(0.3, 1.0, 0.5), "bag": Color(0.15, 0.15, 0.16), "head": "hex",
}

const FIDGETS := {"rui": "wipe", "hex": "visor"}

func _make_rui(parent: Node3D, pos: Vector3) -> Node3D:
	var rui := _place_figure(parent, pos, RUI_SPEC)
	FigureIdle.attach(rui, FIDGETS.rui)
	return rui

func _make_hex(parent: Node3D, pos: Vector3) -> Node3D:
	var hex := _place_figure(parent, pos, HEX_SPEC)
	FigureIdle.attach(hex, FIDGETS.hex)
	return hex

# Faint koi glows that circle the shrine at night once the story frees them
func _build_koi() -> void:
	koi_lights = Node3D.new()
	koi_lights.name = "Koi"
	koi_lights.position = SPOTS.canal
	koi_lights.visible = false
	root.add_child(koi_lights)
	for i in 3:
		var koi := sphere(koi_lights, 0.25, Vector3(cos(i * TAU / 3) * 2.5, -0.15, sin(i * TAU / 3) * 2.5),
			glow_material(Color(0.9, 0.95, 1.0), EMISSION_SIGN))
		koi.scale = Vector3(1, 0.4, 2.2)

# The ending puts koi in place of the glows: three of them, nose to tail round the shrine, lit from within
func show_koi_fish() -> void:
	if koi_lights.has_node("Fish0"):
		return
	for child in koi_lights.get_children():
		child.visible = false
	for i in 3:
		var koi := FishKit.make_koi_from_above(1.5)
		koi.name = "Fish%d" % i
		var a := i * TAU / 3.0
		koi.position = Vector3(cos(a) * 2.5, 0.06, sin(a) * 2.5)
		koi.rotation.y = -a + PI * 0.5
		koi_lights.add_child(koi)

# The way into Rui's shop: a lit doorway in the tower behind her stall, a red noren, a paper lantern and her name
func _build_rui_door() -> void:
	var door := Node3D.new()
	door.name = "RuiDoor"
	door.position = RUI_DOOR
	root.add_child(door)
	var frame := flat_material(Color(0.06, 0.05, 0.05), 0.6)
	box(door, Vector3(1.9, 2.75, 0.5), Vector3(0, 1.37, -0.05), frame)
	box(door, Vector3(1.3, 2.3, 0.05), Vector3(0, 1.15, 0.22), glow_material(Color(1.0, 0.62, 0.32), EMISSION_FILL))
	box(door, Vector3(1.5, 0.12, 0.3), Vector3(0, 0.06, 0.35), kit_step_material())
	for i in 3:
		box(door, Vector3(0.42, 0.7, 0.03), Vector3(-0.44 + i * 0.44, 1.95, 0.3), flat_material(Color(0.6, 0.07, 0.1), 0.9))
	var lantern := sphere(door, 0.24, Vector3(1.2, 2.3, 0.4), glow_material(NEON.red, EMISSION_SIGN))
	lantern.scale = Vector3(1, 1.3, 1)
	neon_text(door, "RUI'S", NEON.amber, Vector3(0, 3.25, 0.5), 0.0, 1.0, NEON.red, 1, EMISSION_HERO)
	light(door, Color(1.0, 0.6, 0.35), Vector3(0, 2.0, 1.2), 1.4, 5.0)

func kit_step_material() -> Material:
	return flat_material(Color(0.3, 0.3, 0.32), 0.7)

# The locals who stop for a word on the quays (Story.passerby has what they say)
func _build_passersby() -> void:
	for id: String in PASSERSBY:
		var spec: Array = PASSERSBY[id]
		var coat: Color = {"courier": Color(0.1, 0.1, 0.14), "watcher": Color(0.2, 0.05, 0.06), "bo": Color(0.15, 0.1, 0.08),
			"yuki": Color(0.08, 0.14, 0.13)}[id]
		kit.person(spec[0], spec[1], coat, id == "courier", spec[2])
		walk_map.add_circle(Vector2(spec[0].x, spec[0].z), 0.4)

# --- Life ---

# People out in the rain along the main quays: standing, walking, some under umbrellas, a few leaning on the
# railings to look at the water. Rui's stall and the shrine steps are left clear.
func _build_crowd() -> void:
	for k in 44:
		var north := k % 2 == 0
		var x := rng.randf_range(-56, SEAWALL_X - 4.0)
		if north and (x > -51 and x < -36 or x > -9 and x < 1 or x > SIDE.x - 2 and x < SIDE.y + 2):
			continue
		if not north and x > CUT.x - 2 and x < CUT.y + 2:
			continue
		var z := rng.randf_range(-FRONT + 1.1, -CANAL_HALF - 1.5) if north else rng.randf_range(CANAL_HALF + 1.5, FRONT - 1.1)
		if not _clear_for_walking(Vector3(x, 0, z)):
			continue
		var pose: int = kit.pick([DistrictKit.Pose.STAND, DistrictKit.Pose.WALK, DistrictKit.Pose.WALK, DistrictKit.Pose.STAND])
		var yaw := rng.randf() * TAU if pose == DistrictKit.Pose.STAND else (PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5)
		kit.person(Vector3(x, QUAY_HEIGHT, z), yaw, kit.pick(DistrictKit.COATS), rng.randf() < 0.5, pose)
		walk_map.add_circle(Vector2(x, z), 0.4)
	var lean := CANAL_HALF + 0.7
	# The watcher and Bo lean on the railings too (PASSERSBY), and stop to talk
	for spec: Array in [[Vector3(-22, QUAY_HEIGHT, -lean), PI], [Vector3(-34, QUAY_HEIGHT, lean), 0.0],
			[Vector3(44, QUAY_HEIGHT, lean), 0.0], [Vector3(SIDE.x - 0.7, QUAY_HEIGHT, -30), -PI * 0.5],
			[Vector3(66, QUAY_HEIGHT, -lean), PI]]:
		kit.person(spec[0], spec[1], kit.pick(DistrictKit.COATS), false, DistrictKit.Pose.LEAN)
		walk_map.add_circle(Vector2(spec[0].x, spec[0].z), 0.4)
	# Steam from street vents along the quays
	for p: Vector3 in [Vector3(-26, QUAY_HEIGHT, -12.0), Vector3(8, QUAY_HEIGHT, 12.5), Vector3(40, QUAY_HEIGHT, -12.5), Vector3(-4, QUAY_HEIGHT, 12.0),
			Vector3(SIDE.y + 2.5, QUAY_HEIGHT, -40), Vector3(72, QUAY_HEIGHT, 12.5)]:
		kit.steam(root, p + Vector3(0, 0.05, 0), 1.0)

# Things on the water: rubbish caught along the walls, glow sticks, candle lanterns drifting past the shrine,
# boats moored at the quiet ends, and a rowing boat with two people and a lamp
func _build_canal_life() -> void:
	var life := Node3D.new()
	life.name = "CanalLife"
	root.add_child(life)
	var wy := 0.01
	var placed := 0
	var c := CANAL_HALF
	while placed < 80:
		var p := Vector3(rng.randf_range(-56, SEAWALL_X - 2.0), wy, rng.randf_range(-c + 0.3, c - 0.3)) if rng.randf() < 0.75 \
			else Vector3(rng.randf_range(SIDE.x + 0.3, SIDE.y - 0.3), wy, rng.randf_range(-48, -c - 0.5))
		if not _clear_of_spots(p, 2.6) or not in_channel(p, 0.2):
			continue
		var near_wall := absf(p.z) > c - 1.9 if p.z >= -c else (p.x < SIDE.x + 2.0 or p.x > SIDE.y - 2.0)
		if not near_wall and rng.randf() < 0.6:
			continue
		kit.debris(p)
		placed += 1
	for k in 14:
		var p := Vector3(rng.randf_range(-54, SEAWALL_X - 4.0), wy + 0.01, rng.randf_range(-c + 1.0, c - 1.0))
		if _clear_of_spots(p, 2.4):
			kit.glow_stick(p)
	for k in 7:
		var p := Vector3(-4.0 + rng.randf_range(-9.0, 9.0), wy + 0.02, rng.randf_range(-7.0, 2.0))
		if _clear_of_spots(p, 2.2):
			kit.candle_lantern(p, p.x * 2.0)
	kit.omni(life, Vector3(-4, 0.4, -2.5), Color(1.0, 0.6, 0.3), 0.8, 6.0, 0.8).name = "CandleGlow"
	for m: Array in MOORED:
		kit.boat(life, m[1], m[0], m[2], m[3])
	# Two people and a lamp in the rowing boat tied up west of the shrine
	var bp: Vector3 = MOORED[-1][0]
	kit.person(bp + Vector3(0.5, 0.3, 0.0), PI * 0.5, Color(0.08, 0.1, 0.12), false, DistrictKit.Pose.SIT)
	kit.person(bp + Vector3(-0.5, 0.3, 0.0), -PI * 0.5, Color(0.2, 0.06, 0.06), true, DistrictKit.Pose.SIT)
	var pole := bp + Vector3(0.9, 0.35, 0.6)
	kit.M.add(DistrictKit.cyl(0.02, 0.025, 1.4, 5), DistrictKit.at(pole + Vector3(0, 0.7, 0)), kit.metal, Color(0.1, 0.1, 0.1))
	kit.G.add(DistrictKit.ball(0.08, 8), DistrictKit.at(pole + Vector3(0, 1.45, 0)), kit.glow, Color(0.6, 0.95, 1.0, 1.4))
	kit.omni(life, pole + Vector3(0, 1.4, 0), Color(0.55, 0.9, 1.0), 1.5, 6.0, 1.5).name = "BoatLamp"

# Room to walk: clear of the gangplanks, Rui's door and the locals who stop to talk
func _clear_for_walking(p: Vector3) -> bool:
	var keep := [RUI_DOOR + Vector3(0, 0, 1.0)]
	for d: String in DOCKS:
		keep.append(DOCKS[d].step)
	for id: String in PASSERSBY:
		keep.append(PASSERSBY[id][0])
	for k: Vector3 in keep:
		if Vector2(p.x, p.z).distance_to(Vector2(k.x, k.z)) < 2.2:
			return false
	return true

func _clear_of_spots(p: Vector3, r: float) -> bool:
	for spot: String in SPOTS:
		if Vector2(p.x, p.z).distance_to(Vector2(SPOTS[spot].x, SPOTS[spot].z)) < r:
			return false
	return Vector2(p.x, p.z).distance_to(Vector2(BARGE_START.x, BARGE_START.z)) > 3.5
