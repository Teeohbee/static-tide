class_name OuterWard
extends RefCounted
# The ward past the old slice's edges, built into the same DistrictKit as the rest:
#   the Washline Cut, a narrow residential canal south off the main canal, strung with laundry and houseboats,
#   the Arcade Basin at its end, a flooded square in front of the Sunken Arcade,
#   the Floodgate, where the main canal passes the seawall under TIDEWARDEN's lifted sluice gate,
#   and the Halcyon Estuary beyond it: a container pier, a breakwater, the estuary light and the harbour boom,
#   with Upper Halcyon, the dry city, lit up across the water.
# The layout constants (CUT, BASIN, SEAWALL_X, ESTUARY) live in WardBuilder with the water rects.
#
# Deck budget: the skyline is one MultiMesh in an unshaded shader, the bridge and far lights are one merged
# mesh, and everything small goes through the kit's mergers. Lights are the kit's (distance-faded by the ward).

const SEAWALL_TOP := 6.0
const BOOM_X := 234.0  # Upper Halcyon's harbour boom, the edge of the water you can sail
const ARCADE_SIGN_COLOR := Color(1.0, 0.3, 0.65)
const PORT_Z := -100.0  # The container pier's edge, on the estuary's north shore
const BREAKWATER_Z := 80.0

# Paving for the new quays, as [corner, size] like WardBuilder's own strips (none overlap)
static func quay_strips() -> Array:
	return [
		[Vector3(WardBuilder.CUT.x - 6, 0, WardBuilder.FRONT), Vector3(6, 0, 50 - WardBuilder.FRONT)],  # cut, west
		[Vector3(WardBuilder.CUT.y, 0, WardBuilder.FRONT), Vector3(6, 0, 50 - WardBuilder.FRONT)],  # cut, east
		[Vector3(-46, 0, 50), Vector3(WardBuilder.CUT.x + 46, 0, 6)],  # basin, north-west
		[Vector3(WardBuilder.CUT.y, 0, 50), Vector3(8 - WardBuilder.CUT.y, 0, 6)],  # basin, north-east
		[Vector3(-46, 0, 56), Vector3(6, 0, 34)],  # basin, west
		[Vector3(2, 0, 56), Vector3(6, 0, 34)],  # basin, east
		[Vector3(-40, 0, 84), Vector3(42, 0, 6)],  # basin, south (the arcade's forecourt)
	[Vector3(92, 0, PORT_Z - 14), Vector3(BOOM_X + 6 - 92, 0, 14)],  # the container pier
	]

var b: WardBuilder
var kit: DistrictKit
var rng: RandomNumberGenerator
var root: Node3D
var arcade_sign_light: OmniLight3D
var skyline_material: ShaderMaterial
var searchlight_material: ShaderMaterial
var far_light_material: ShaderMaterial

# Water edges for kerbs, railings, lamps and mooring posts: [from, to, out over the water]
static func edges(y: float) -> Array:
	var c := WardBuilder.CANAL_HALF
	return [
		[Vector3(WardBuilder.CUT.x, y, c), Vector3(WardBuilder.CUT.x, y, WardBuilder.BASIN.position.y), Vector3(1, 0, 0)],
		[Vector3(WardBuilder.CUT.y, y, c), Vector3(WardBuilder.CUT.y, y, WardBuilder.BASIN.position.y), Vector3(-1, 0, 0)],
		[Vector3(WardBuilder.BASIN.position.x, y, WardBuilder.BASIN.position.y), Vector3(WardBuilder.CUT.x, y, WardBuilder.BASIN.position.y), Vector3(0, 0, 1)],
		[Vector3(WardBuilder.CUT.y, y, WardBuilder.BASIN.position.y), Vector3(WardBuilder.BASIN.end.x, y, WardBuilder.BASIN.position.y), Vector3(0, 0, 1)],
		[Vector3(WardBuilder.BASIN.position.x, y, WardBuilder.BASIN.position.y), Vector3(WardBuilder.BASIN.position.x, y, WardBuilder.BASIN.end.y), Vector3(1, 0, 0)],
		[Vector3(WardBuilder.BASIN.end.x, y, WardBuilder.BASIN.position.y), Vector3(WardBuilder.BASIN.end.x, y, WardBuilder.BASIN.end.y), Vector3(-1, 0, 0)],
		# Either side of the arcade, which stands in the water
		[Vector3(WardBuilder.BASIN.position.x, y, WardBuilder.BASIN.end.y), Vector3(-31, y, WardBuilder.BASIN.end.y), Vector3(0, 0, -1)],
		[Vector3(-7, y, WardBuilder.BASIN.end.y), Vector3(WardBuilder.BASIN.end.x, y, WardBuilder.BASIN.end.y), Vector3(0, 0, -1)],
		[Vector3(96, y, PORT_Z), Vector3(BOOM_X, y, PORT_Z), Vector3(0, 0, 1)],
	]

func _init(builder: WardBuilder) -> void:
	b = builder
	kit = builder.kit
	rng = builder.rng
	root = builder.root

func build() -> void:
	_build_washline()
	_build_arcade()
	_build_floodgate()
	_build_estuary()
	_build_skyline()
	_build_life()
	# The builder holds this outer ward, so holding the builder back would keep both alive forever. It's only
	# needed while building.
	b = null

static func frame(pos: Vector3, normal: Vector3) -> Transform3D:
	return WardBuilder.facade_frame(pos, normal)

# --- The Washline Cut ---

func _build_washline() -> void:
	var cut := Node3D.new()
	cut.name = "WashlineCut"
	root.add_child(cut)
	var y := WardBuilder.QUAY_HEIGHT
	# Walk-ups either side, lower and older than the shop fronts on the main canal, tall towers behind
	_residential(cut, Vector3(WardBuilder.CUT.x - 6, y, WardBuilder.FRONT + 1), Vector3(0, 0, 1), 50 - WardBuilder.FRONT - 1, Vector3(1, 0, 0))
	_residential(cut, Vector3(WardBuilder.CUT.y + 6, y, WardBuilder.FRONT + 1), Vector3(0, 0, 1), 50 - WardBuilder.FRONT - 1, Vector3(-1, 0, 0))
	# Laundry across the water, between the balconies, and a few lantern strings
	var z := WardBuilder.FRONT + 3.0
	while z < 48.0:
		var y1 := rng.randf_range(6.5, 12.0)
		var a := Vector3(WardBuilder.CUT.x - 5.8, y1, z)
		var e := Vector3(WardBuilder.CUT.y + 5.8, y1 + rng.randf_range(-1.2, 1.2), z + rng.randf_range(-1.5, 1.5))
		if rng.randf() < 0.5:
			kit.cable(cut, a + Vector3(0, 2.0, 0), e + Vector3(0, 2.0, 0))
		_laundry_line(a, e)
		z += rng.randf_range(3.0, 5.5)
	b.neon_text(cut, "B\nA\nT\nH\nS", WardBuilder.NEON.cyan, Vector3(WardBuilder.CUT.x - 5.4, 7.5, 24), PI / 2, 1.2, WardBuilder.NEON.pink)
	b.neon_text(cut, "ROOMS", WardBuilder.NEON.amber, Vector3(WardBuilder.CUT.y + 5.2, 6.0, 38), -PI / 2, 1.0, Color(0, 0, 0, 0), 2)
	b.neon_text(cut, "WASHLINE", WardBuilder.NEON.pink, Vector3(WardBuilder.CUT.y + 5.2, 10.0, 20), -PI / 2, 1.4, WardBuilder.NEON.cyan)
	# Warm windows in the houseboats, and their people
	for m: Array in WardBuilder.MOORED:
		if String(m[1]).begins_with("boat-house"):
			var p: Vector3 = m[0]
			kit.omni(cut, p + Vector3(0.6, 1.6, 0), Color(1.0, 0.62, 0.35), 1.4, 6.0, 0.8).name = "Houseboat"
			for k in 3:
				kit.G.add(ProcMesh.rounded_box(Vector3(0.05, 0.5, 0.7), 0.01), DistrictKit.at(p + Vector3(1.78, 1.5, -1.6 + k * 1.4)),
					kit.glow, Color(1.0, 0.65, 0.35, 0.6))
			for k in rng.randi_range(2, 4):
				var pot := p + Vector3(rng.randf_range(-1.0, 1.0), 2.75, rng.randf_range(-2.2, 2.2))
				kit.M.add(DistrictKit.cyl(0.14, 0.1, 0.22, 6), DistrictKit.at(pot), kit.paint, Color(0.4, 0.2, 0.12))
				kit.M.add(DistrictKit.ball(0.2, 6), DistrictKit.at(pot + Vector3(0, 0.25, 0)), kit.paint, Color(0.1, 0.25, 0.12))

# A row of concrete walk-ups from DistrictKit, fronts on the line from start along `along`, facing `normal`,
# with laundry poles off some balconies and Kenney towers set back behind
func _residential(parent: Node3D, start: Vector3, along: Vector3, length: float, normal: Vector3) -> void:
	var d := 0.0
	while d < length - 3.0:
		# Every other one a Kenney block: they're quicker to build than a fully detailed walk-up
		var model: String = kit.pick(DistrictKit.K_NEAR)
		var kw := kit.kenney_width(model)
		if rng.randf() < 0.5 and d + kw <= length:
			kit.kenney_building(parent, frame(start + along * (d + kw / 2), normal), model, 0.0)
			d += kw + 0.1
			continue
		var w := minf(rng.randf_range(6.0, 9.5), length - d)
		var h := rng.randf_range(11.0, 20.0)
		kit.building(parent, frame(start + along * (d + w / 2), normal), w - 0.2, h, rng.randf_range(8, 10), true, rng.randf() < 0.35)
		d += w
	d = rng.randf_range(2.0, 6.0)
	while d < length - 6.0:
		var w := kit.kenney_tower(parent, frame(start + along * d, normal), 0.0, rng.randf_range(15.0, 20.0))
		d += w + rng.randf_range(3.0, 8.0)

# A sagging line with washing pegged on it: shirts, sheets and towels in faded colours
func _laundry_line(a: Vector3, e: Vector3) -> void:
	var pts := ProcMesh.catenary(a, e, rng.randf_range(0.5, 1.2), 14)
	kit.M.add(ProcMesh.tube(pts, 0.012, 3), Transform3D.IDENTITY, kit.metal, Color(0.08, 0.08, 0.08))
	var cloths := [Color(0.75, 0.72, 0.65), Color(0.2, 0.3, 0.45), Color(0.6, 0.18, 0.2), Color(0.85, 0.8, 0.55),
		Color(0.3, 0.45, 0.35), Color(0.15, 0.15, 0.17), Color(0.7, 0.45, 0.5)]
	var along := (e - a).normalized()
	var yaw := atan2(-along.z, along.x)
	for k in range(1, pts.size() - 1):
		if rng.randf() < 0.3:
			continue
		var w := rng.randf_range(0.4, 0.9)
		var h := rng.randf_range(0.5, 1.1)
		var p := pts[k] + Vector3(0, -h * 0.5, 0)
		kit.M.add(ProcMesh.rounded_box(Vector3(w, h, 0.03), 0.01), DistrictKit.at(p, Vector3(rng.randf_range(-0.1, 0.1), yaw, 0)),
			kit.paint, cloths[rng.randi() % cloths.size()])

# --- The Arcade Basin and the Sunken Arcade ---

func _build_arcade() -> void:
	var basin := Node3D.new()
	basin.name = "ArcadeBasin"
	root.add_child(basin)
	var y := WardBuilder.QUAY_HEIGHT
	var r := WardBuilder.BASIN
	_residential(basin, Vector3(r.position.x - 6, y, r.position.y + 1), Vector3(0, 0, 1), r.size.y + 4, Vector3(1, 0, 0))
	_residential(basin, Vector3(r.end.x + 6, y, r.position.y + 1), Vector3(0, 0, 1), r.size.y + 4, Vector3(-1, 0, 0))
	_residential(basin, Vector3(r.position.x, y, r.end.y + 6), Vector3(1, 0, 0), 8, Vector3(0, 0, -1))
	_residential(basin, Vector3(-7, y, r.end.y + 6), Vector3(1, 0, 0), 9, Vector3(0, 0, -1))
	# The arcade: a wide block standing in the water, its ground floor flooded to the ceiling's knees
	var front := r.end.y
	var ax := -19.0
	var aw := 23.0
	var ah := 15.0
	var body := MeshInstance3D.new()
	body.mesh = ProcMesh.rounded_box(Vector3(aw, ah + 3.0, 16), 0.2)
	body.material_override = kit.concrete
	body.position = Vector3(ax, ah * 0.5 - 1.5, front + 8.0 + 0.6)
	basin.add_child(body)
	var f := frame(Vector3(ax, 0, front + 0.6), Vector3(0, 0, -1))
	var dark := Color(0.03, 0.03, 0.04)
	# The flooded ground floor: a dark hall behind square pillars, its cabinets still lit under the water line
	kit.fbox(f, Vector3(aw - 2.0, 4.2, 0.4), Vector3(0, 1.6, -0.1), kit.paint, dark, 0.02)
	for k in 6:
		var px := -aw * 0.5 + 1.2 + k * (aw - 2.4) / 5.0
		kit.fbox(f, Vector3(0.9, 4.6, 0.9), Vector3(px, 1.8, 0.3), kit.paint, Color(0.32, 0.3, 0.33), 0.06)
	var screens := [WardBuilder.NEON.cyan, WardBuilder.NEON.pink, WardBuilder.NEON.violet, WardBuilder.NEON.amber, WardBuilder.NEON.green]
	for k in 9:
		var cx := -aw * 0.5 + 2.4 + k * (aw - 4.8) / 8.0
		var tilt := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.1, 0.1))
		kit.fbox(f, Vector3(1.0, 1.9, 0.9), Vector3(cx, 0.45, 1.2), kit.paint, Color(0.08, 0.06, 0.1), 0.04, tilt)
		var cabinet := AdvertScreen.make(Vector2(0.75, 0.55), 100 + k, screens[k % screens.size()], screens[(k + 1) % screens.size()],
			0.25 if k % 3 == 0 else 1.0)
		cabinet.transform = f * Transform3D(Basis.from_euler(tilt), Vector3(cx, 1.05, 1.67))
		basin.add_child(cabinet)
	# Two claw machines on the forecourt edge: glass boxes lit from inside, half full of water
	for cx: float in [-aw * 0.5 - 2.0, aw * 0.5 + 2.0]:
		var base := Vector3(cx, y, -1.8)
		kit.fbox(f, Vector3(1.3, 1.0, 1.3), base + Vector3(0, 0.5, 0), kit.paint, Color(0.6, 0.1, 0.2), 0.05)
		kit.fbox(f, Vector3(1.2, 1.3, 1.2), base + Vector3(0, 1.65, 0), kit.glow, Color(0.6, 0.9, 1.0, 0.25), 0.02, Vector3.ZERO, kit.G)
		kit.fbox(f, Vector3(1.3, 0.3, 1.3), base + Vector3(0, 2.45, 0), kit.paint, Color(0.6, 0.1, 0.2), 0.05)
		kit.omni(basin, f * (base + Vector3(0, 1.6, 0.8)), Color(0.5, 0.85, 1.0), 1.0, 4.0, 0.8).name = "ClawMachine"
	# Upstairs: a band of light boxes, then the sign
	for k in 7:
		var lx := -aw * 0.5 + 1.8 + k * (aw - 3.6) / 6.0
		kit.fbox(f, Vector3(2.4, 1.6, 0.25), Vector3(lx, 6.2, 0.15), kit.paint, Color(0.05, 0.05, 0.06), 0.03)
		var board := AdvertScreen.make(Vector2(2.2, 1.4), 200 + k, screens[(k + 2) % screens.size()], screens[(k + 4) % screens.size()], 0.55)
		board.transform = f * Transform3D(Basis.IDENTITY, Vector3(lx, 6.2, 0.29))
		basin.add_child(board)
	b.neon_text(basin, "HI-SCORE", WardBuilder.NEON.pink, Vector3(ax, 10.8, front + 0.2), PI, 3.0, WardBuilder.NEON.cyan, 1, WardBuilder.EMISSION_HERO)
	b.neon_text(basin, "ゲームセンター", WardBuilder.NEON.cyan, Vector3(ax, 8.3, front + 0.2), PI, 1.3)
	b.neon_text(basin, "100円", WardBuilder.NEON.amber, Vector3(ax + 7.5, 4.6, front + 0.3), PI, 0.8, Color(0, 0, 0, 0), 2)
	kit.omni(basin, Vector3(ax, 3.0, front - 3.0), Color(0.75, 0.4, 1.0), 2.5, 12.0, 1.0).name = "ArcadeGlow"
	arcade_sign_light = kit.omni(basin, Vector3(ax, 12.0, front - 4.0), ARCADE_SIGN_COLOR, 3.0, 16.0, 1.0)
	arcade_sign_light.name = "ArcadeSign"
	# Neon tubes up the corners and along the roofline
	for side: float in [-1.0, 1.0]:
		kit.G.add(ProcMesh.tube(PackedVector3Array([f * Vector3(side * (aw * 0.5 - 0.2), 4.4, 0.2), f * Vector3(side * (aw * 0.5 - 0.2), ah - 0.4, 0.2)]), 0.07, 5),
			Transform3D.IDENTITY, kit.glow, Color(0.2, 0.85, 1.0, 1.6))
	kit.G.add(ProcMesh.tube(PackedVector3Array([f * Vector3(-aw * 0.5 + 0.2, ah - 0.4, 0.2), f * Vector3(aw * 0.5 - 0.2, ah - 0.4, 0.2)]), 0.07, 5),
		Transform3D.IDENTITY, kit.glow, Color(1.0, 0.25, 0.65, 1.6))
	# Prize capsules and tokens bobbing in front of it
	for k in 30:
		var p := Vector3(ax + rng.randf_range(-11, 11), 0.02, front - rng.randf_range(0.6, 7.0))
		if p.distance_to(WardBuilder.SPOTS.arcade) < 2.4:
			continue
		if rng.randf() < 0.6:
			kit.G.add(DistrictKit.cyl(0.05, 0.05, 0.015, 8), DistrictKit.at(p, Vector3(0, 0, rng.randf_range(-0.3, 0.3))), kit.glow, Color(1.0, 0.75, 0.3, 0.6))
		else:
			var cap: Color = screens[rng.randi() % screens.size()]
			kit.M.add(DistrictKit.ball(0.12, 8), DistrictKit.at(p), kit.paint, cap * 0.7)
	# The basin's north quays: benches under a lantern string, where the cut opens out
	kit.cable(basin, Vector3(-44, 7.5, 52), Vector3(-28, 7.8, 53))
	kit.cable(basin, Vector3(-10, 7.5, 53), Vector3(6, 7.2, 52))
	b.neon_text(basin, "LAUNDROMAT", WardBuilder.NEON.cyan, Vector3(r.position.x - 5.2, 6.5, 70), PI / 2, 1.0, WardBuilder.NEON.violet)
	b.neon_text(basin, "TEA", WardBuilder.NEON.amber, Vector3(r.end.x + 5.2, 5.0, 64), -PI / 2, 1.2, Color(0, 0, 0, 0), 2)

# --- The Floodgate and the seawall ---

func _build_floodgate() -> void:
	var gate := Node3D.new()
	gate.name = "Floodgate"
	root.add_child(gate)
	var x0 := WardBuilder.SEAWALL_X
	var x1 := x0 + 8.0
	var xm := (x0 + x1) * 0.5
	var c := WardBuilder.CANAL_HALF
	# The seawall: a long, thick wall the ward sits behind, broken only by the gate
	for span: Array in [[PORT_Z - 14.0, -c - 7.0], [c + 7.0, BREAKWATER_Z + 8.0]]:
		var lo: float = span[0]
		var hi: float = span[1]
		var wall := MeshInstance3D.new()
		wall.mesh = ProcMesh.rounded_box(Vector3(x1 - x0, SEAWALL_TOP + 3.0, hi - lo), 0.15)
		wall.material_override = kit.concrete
		wall.position = Vector3(xm, (SEAWALL_TOP - 3.0) * 0.5, (lo + hi) * 0.5)
		gate.add_child(wall)
		kit.railing(Vector3(x1 - 0.3, SEAWALL_TOP, lo), Vector3(x1 - 0.3, SEAWALL_TOP, hi))
		# A dark tide line along the estuary face, and lamps on top looking out over the water
		kit.M.add(ProcMesh.rounded_box(Vector3(0.05, 1.4, hi - lo), 0.01), DistrictKit.at(Vector3(x1 + 0.01, 0.6, (lo + hi) * 0.5)),
			kit.paint, Color(0.06, 0.07, 0.06))
		var z := lo + 10.0
		while z < hi - 6.0:
			kit.lamp(gate, Vector3(x1 - 0.6, SEAWALL_TOP, z), Vector3(1, 0, 0))
			z += 26.0
	# Two gate towers on the quay ends, striped for ships, red lights on top
	var tower_size := Vector3(9.0, 24.0, 7.0)
	var stripe := QuadMesh.new()
	stripe.size = Vector2(1.1, 0.8)
	for side: float in [-1.0, 1.0]:
		var zc: float = side * (c + 3.5)
		var tower := MeshInstance3D.new()
		tower.mesh = ProcMesh.rounded_box(tower_size, 0.2)
		tower.material_override = kit.concrete
		tower.position = Vector3(xm, 12.0 - 2.0, zc)
		gate.add_child(tower)
		var face_z: float = zc - side * 3.5
		for k in 8:
			var col := Color(0.85, 0.65, 0.1) if k % 2 == 0 else Color(0.04, 0.04, 0.04)
			for face: float in [-1.0, 1.0]:
				var x := xm + face * (tower_size.x * 0.5 + 0.02)
				var at := Vector3(x, 2.0 + k * 0.8, face_z + side * 0.6)
				kit.M.add(stripe, frame(at, Vector3.RIGHT * face), kit.paint, col)
		kit.G.add(DistrictKit.ball(0.35, 8), DistrictKit.at(Vector3(xm, 22.4, zc)), kit.glow, Color(1.0, 0.1, 0.08, 2.5))
		kit.omni(gate, Vector3(xm, 21.0, zc), Color(1.0, 0.15, 0.1), 2.0, 14.0, 1.2).name = "GateBeacon"
		# Floodlights either side of the tower, on the canal and on the estuary
		for fx: float in [x0 - 0.6, x1 + 0.6]:
			var lamp_at := Vector3(fx, 7.5, face_z - side * 0.4)
			kit.G.add(ProcMesh.rounded_box(Vector3(0.6, 0.35, 0.6), 0.03), DistrictKit.at(lamp_at), kit.glow, Color(1.0, 0.7, 0.4, 1.8))
			var flood := SpotLight3D.new()
			flood.light_color = Color(1.0, 0.68, 0.38)
			flood.light_energy = 5.0
			flood.spot_range = 20.0
			flood.spot_angle = 50.0
			flood.light_volumetric_fog_energy = 1.5
			flood.position = lamp_at
			gate.add_child(flood)
			flood.look_at(Vector3(fx + signf(fx - xm) * 6.0, 0.0, 0.0))
			kit.lights.append(flood)
		# Gantry rails up the tower faces, which the gate rode
		for dx: float in [-2.6, 2.6]:
			kit.M.add(ProcMesh.rounded_box(Vector3(0.5, 19.0, 0.5), 0.04), DistrictKit.at(Vector3(xm + dx, 9.5, face_z + side * 0.2)), kit.metal, Color(0.22, 0.13, 0.08))
	# The sluice gate itself, winched up and left hanging: a ribbed slab of rusted steel across the canal
	var slab_y := 11.5  # Its bottom edge 8.5 m up: the barge and its camera pass under
	kit.M.add(ProcMesh.rounded_box(Vector3(2.0, 6.0, c * 2.0 + 0.4), 0.1), DistrictKit.at(Vector3(xm, slab_y, 0)), kit.metal, Color(0.26, 0.14, 0.09))
	for k in 5:
		var ry := slab_y - 2.6 + k * 1.3
		for sx: float in [-1.08, 1.08]:
			kit.M.add(ProcMesh.rounded_box(Vector3(0.18, 0.22, c * 2.0), 0.03), DistrictKit.at(Vector3(xm + sx, ry, 0)), kit.metal, Color(0.2, 0.1, 0.06))
	for k in 7:
		var zz := -c + 1.5 + k * (c * 2.0 - 3.0) / 6.0
		var pts := PackedVector3Array()
		for j in 6:
			pts.append(Vector3(xm - 1.1, slab_y - 3.0 - j * 0.12, zz + sin(j * 1.3 + k) * 0.05))
		kit.M.add(ProcMesh.tube(pts, 0.05, 4), Transform3D.IDENTITY, kit.paint, Color(0.1, 0.18, 0.08))  # Weed
	kit.M.add(ProcMesh.rounded_box(Vector3(3.0, 1.2, c * 2.0 + 7.0), 0.06), DistrictKit.at(Vector3(xm, 20.4, 0)), kit.metal, Color(0.12, 0.12, 0.13))
	b.neon_text(gate, "TIDEWARDEN", WardBuilder.NEON.red, Vector3(x0 + 2.9, slab_y + 0.3, 0), -PI / 2, 2.0, Color(0, 0, 0, 0), NeonSign.Flicker.BROKEN, WardBuilder.EMISSION_HERO)
	b.neon_text(gate, "SALTLIGHT WARD", WardBuilder.NEON.amber, Vector3(x1 - 2.9, slab_y + 0.3, 0), PI / 2, 1.4, WardBuilder.NEON.pink)
	b.neon_text(gate, "SLUICE 03", WardBuilder.NEON.amber, Vector3(x0 - 0.15, 4.5, -c - 1.0), -PI / 2, 0.9)
	b.neon_text(gate, "SLUICE 03", WardBuilder.NEON.amber, Vector3(x1 + 0.15, 4.5, c + 1.0), PI / 2, 0.9)

# --- The Halcyon Estuary ---

func _build_estuary() -> void:
	var bay := Node3D.new()
	bay.name = "Estuary"
	root.add_child(bay)
	_build_port(bay)
	_build_breakwater(bay)
	_build_estuary_light(bay)
	_build_boom(bay)
	# Ships at anchor beyond the boom, decks lit, and a ferry crossing back and forth in front of the city
	# Drawn as hazed silhouettes like the skyline behind them: in the scene's fog they took the sky's colour
	var ship := kit.boat(bay, "ship-cargo-a", Vector3(270, -0.6, -50), PI * 0.42, 6.0)
	ship.name = "CargoShip"
	_silhouette(ship)
	_ship_lights(Vector3(270, 0, -50), PI * 0.42, 60.0, 14.0)
	var tanker := kit.boat(bay, "ship-cargo-a", Vector3(292, -0.6, 70), PI * 0.55, 5.0)
	tanker.name = "Tanker"
	_silhouette(tanker)
	_ship_lights(Vector3(292, 0, 70), PI * 0.55, 50.0, 12.0)
	var ferry := kit.boat(bay, "ship-ocean-liner-small", Vector3(256, -0.3, -120), 0.0, 3.0)
	ferry.name = "Ferry"
	_silhouette(ferry)
	var ferry_glow := DistrictKit.ball(1.0, 6)
	var lit := MeshInstance3D.new()
	lit.mesh = ferry_glow
	lit.material_override = _far_lights()
	lit.scale = Vector3(4.0, 0.25, 18.0)
	lit.position = Vector3(0, 9.0, 0)
	lit.set_instance_shader_parameter(&"energy", 1.0)
	ferry.add_child(lit)
	var tween := root.create_tween().set_loops()
	tween.tween_property(ferry, "position:z", 110.0, 150.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: ferry.rotation.y = PI)
	tween.tween_property(ferry, "position:z", -120.0, 150.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: ferry.rotation.y = 0.0)
	b.neon_text(bay, "PIER 9", WardBuilder.NEON.amber, Vector3(108, 9.0, PORT_Z - 13.2), 0.0, 1.6)
	b.neon_text(bay, "HALCYON FREIGHT", WardBuilder.NEON.cyan, Vector3(176, 13.0, PORT_Z - 13.2), 0.0, 1.8, Color(0, 0, 0, 0), 2)

# The north shore: a container pier with warehouses behind, two gantry cranes and stacked boxes
func _build_port(bay: Node3D) -> void:
	var y := WardBuilder.QUAY_HEIGHT
	var back := PORT_Z - 14.0
	var x := 94.0
	while x < BOOM_X - 6.0:
		var model := "building-%s" % ["a", "b", "c", "f", "g", "h", "k", "m"][rng.randi() % 8]
		var ab := KenneyKit.bounds("city-industrial", model)
		var s := 7.5
		var w := ab.size.x * s
		kit.kenney_place(bay, frame(Vector3(x + w * 0.5, y, back), Vector3(0, 0, 1)), "city-industrial", model, 0.0, s,
			kit.pick(DistrictKit.K_TINTS) * 0.85)
		x += w + rng.randf_range(0.5, 3.0)
	for cx: float in [104.0, 210.0]:
		kit.kenney_place(bay, frame(Vector3(cx, y, back - 10.0), Vector3(0, 0, 1)), "city-industrial", "chimney-large", 0.0, 9.0, Color(0.4, 0.4, 0.42), false)
		kit.steam(bay, Vector3(cx, y + 15.5, back - 10.0), 3.0)
	# Containers, stacked two to four high in rows along the pier
	var cols := [Color(0.5, 0.18, 0.1), Color(0.1, 0.3, 0.38), Color(0.15, 0.2, 0.45), Color(0.6, 0.58, 0.52), Color(0.55, 0.4, 0.1), Color(0.18, 0.35, 0.2)]
	for row in 3:
		var zc := PORT_Z - 4.0 - row * 3.0
		var cx := 128.0
		while cx < 200.0:
			if rng.randf() < 0.2:
				cx += 13.0
				continue
			for k in rng.randi_range(1, 4 - row % 2):
				kit.M.add(ProcMesh.rounded_box(Vector3(12.0, 2.55, 2.45), 0.05), DistrictKit.at(Vector3(cx, y + 1.3 + k * 2.6, zc)), kit.paint, cols[rng.randi() % cols.size()])
				for rib in 5:
					kit.M.add(ProcMesh.rounded_box(Vector3(0.08, 2.4, 2.5), 0.01), DistrictKit.at(Vector3(cx - 5.0 + rib * 2.5, y + 1.3 + k * 2.6, zc)), kit.paint, Color(0.1, 0.1, 0.1))
			cx += 12.6
	# Sodium floodlights on tall poles along the pier
	for px: float in [112.0, 160.0, 206.0]:
		kit.M.add(DistrictKit.cyl(0.15, 0.2, 14.0, 6), DistrictKit.at(Vector3(px, y + 7.0, PORT_Z - 2.0)), kit.metal, Color(0.1, 0.1, 0.1))
		kit.G.add(ProcMesh.rounded_box(Vector3(1.6, 0.4, 0.6), 0.03), DistrictKit.at(Vector3(px, y + 14.0, PORT_Z - 1.6)), kit.glow, Color(1.0, 0.6, 0.25, 2.0))
		kit.omni(bay, Vector3(px, y + 12.0, PORT_Z + 4.0), Color(1.0, 0.58, 0.25), 5.0, 34.0, 1.2).name = "PierFlood"
	# Gantry cranes: legs either side of the containers, a boom out over the water, a red light at the tip
	for gx: float in [140.0, 186.0]:
		var crane := Color(0.75, 0.55, 0.12)
		for lx: float in [-5.0, 5.0]:
			for lz: float in [PORT_Z - 12.0, PORT_Z - 1.0]:
				kit.M.add(ProcMesh.rounded_box(Vector3(0.9, 24.0, 0.9), 0.05), DistrictKit.at(Vector3(gx + lx, y + 12.0, lz)), kit.paint, crane)
		kit.M.add(ProcMesh.rounded_box(Vector3(12.0, 1.4, 1.4), 0.05), DistrictKit.at(Vector3(gx, y + 24.0, PORT_Z - 12.0)), kit.paint, crane)
		kit.M.add(ProcMesh.rounded_box(Vector3(12.0, 1.4, 1.4), 0.05), DistrictKit.at(Vector3(gx, y + 24.0, PORT_Z - 1.0)), kit.paint, crane)
		kit.M.add(ProcMesh.rounded_box(Vector3(2.0, 1.6, 52.0), 0.05), DistrictKit.at(Vector3(gx, y + 26.0, PORT_Z + 8.0)), kit.paint, crane)
		kit.M.add(ProcMesh.rounded_box(Vector3(4.0, 3.0, 3.5), 0.05), DistrictKit.at(Vector3(gx, y + 24.0, PORT_Z + 4.0)), kit.paint, Color(0.2, 0.2, 0.22))
		kit.M.add(ProcMesh.tube(PackedVector3Array([Vector3(gx, y + 25.0, PORT_Z + 18.0), Vector3(gx, y + 8.0, PORT_Z + 18.0)]), 0.04, 4), Transform3D.IDENTITY, kit.metal, Color(0.05, 0.05, 0.05))
		kit.G.add(DistrictKit.ball(0.4, 8), DistrictKit.at(Vector3(gx, y + 27.2, PORT_Z + 33.0)), kit.glow, Color(1.0, 0.1, 0.08, 2.5))
		kit.G.add(ProcMesh.rounded_box(Vector3(1.0, 0.2, 1.0), 0.02), DistrictKit.at(Vector3(gx, y + 25.1, PORT_Z + 4.0)), kit.glow, Color(1.0, 0.7, 0.35, 1.5))
		kit.omni(bay, Vector3(gx, y + 22.0, PORT_Z + 4.0), Color(1.0, 0.65, 0.3), 3.0, 22.0, 1.0).name = "CraneLamp"

# The south shore: a rubble breakwater, sailboats tied up inside it, and a little lighthouse at its end
func _build_breakwater(bay: Node3D) -> void:
	var x := 92.0
	while x < BOOM_X + 4.0:
		for k in 3:
			var p := Vector3(x + rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 1.4) + k * 0.4, BREAKWATER_Z + 2.0 + k * 2.2 + rng.randf_range(-0.6, 0.6))
			var size := Vector3(rng.randf_range(1.8, 3.2), rng.randf_range(1.4, 2.4), rng.randf_range(1.8, 3.0))
			var rot := Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
			kit.M.add(ProcMesh.rounded_box(size, 0.2), DistrictKit.at(p, rot), kit.paint, Color(0.3, 0.3, 0.32) * rng.randf_range(0.7, 1.1))
		x += rng.randf_range(2.0, 3.0)
	for sx: float in [140.0, 154.0, 168.0]:
		var boat := kit.boat(bay, "boat-sail-a" if int(sx) % 28 == 0 else "boat-sail-b", Vector3(sx, -0.15, BREAKWATER_Z - 3.5), PI * 0.5, 2.0)
		boat.name = "Sailboat"
	# The lighthouse
	var lx := BOOM_X - 4.0
	var lz := BREAKWATER_Z + 4.0
	for k in 6:
		var col := Color(0.85, 0.85, 0.82) if k % 2 == 0 else Color(0.7, 0.12, 0.1)
		kit.M.add(DistrictKit.cyl(1.6 - k * 0.12, 1.7 - k * 0.12, 2.0, 12), DistrictKit.at(Vector3(lx, 2.0 + k * 2.0, lz)), kit.paint, col)
	kit.G.add(DistrictKit.cyl(0.9, 0.9, 1.2, 10), DistrictKit.at(Vector3(lx, 13.6, lz)), kit.glow, Color(1.0, 0.92, 0.7, 2.0))
	kit.M.add(DistrictKit.cyl(0.2, 1.3, 0.8, 10), DistrictKit.at(Vector3(lx, 14.6, lz)), kit.metal, Color(0.1, 0.1, 0.1))
	_sweeping_beam(bay, Vector3(lx, 13.6, lz), Color(1.0, 0.9, 0.7), 0.18)

# The estuary light: a lattice tower on a concrete caisson, out in the water, with the fishing spot beside it
func _build_estuary_light(bay: Node3D) -> void:
	var p: Vector3 = WardBuilder.OBSTACLES[0][0]
	kit.M.add(DistrictKit.cyl(3.0, 3.2, 3.0, 16), DistrictKit.at(p + Vector3(0, 0.0, 0)), kit.paint, Color(0.35, 0.34, 0.33))
	kit.M.add(DistrictKit.cyl(3.05, 3.05, 0.5, 16), DistrictKit.at(p + Vector3(0, 0.3, 0)), kit.paint, Color(0.8, 0.6, 0.1))
	var legs := []
	for k in 4:
		var a := k * TAU / 4.0 + PI / 4.0
		legs.append(Vector3(cos(a), 0, sin(a)))
	var top := p + Vector3(0, 11.0, 0)
	for l: Vector3 in legs:
		kit.M.add(ProcMesh.tube(PackedVector3Array([p + Vector3(0, 1.5, 0) + l * 2.0, top + l * 0.7]), 0.08, 5), Transform3D.IDENTITY, kit.metal, Color(0.15, 0.15, 0.16))
	for k in 4:
		var h := 3.0 + k * 2.2
		var r := 2.0 - (h - 1.5) / 9.5 * 1.3
		for i in 4:
			var a: Vector3 = legs[i]
			var e: Vector3 = legs[(i + 1) % 4]
			kit.M.add(ProcMesh.tube(PackedVector3Array([p + Vector3(0, h, 0) + a * r, p + Vector3(0, h + 2.2, 0) + e * (r - 0.3)]), 0.04, 4), Transform3D.IDENTITY, kit.metal, Color(0.15, 0.15, 0.16))
	kit.M.add(ProcMesh.rounded_box(Vector3(2.2, 0.2, 2.2), 0.03), DistrictKit.at(top), kit.metal, Color(0.12, 0.12, 0.13))
	kit.G.add(DistrictKit.cyl(0.45, 0.45, 0.8, 10), DistrictKit.at(top + Vector3(0, 0.6, 0)), kit.glow, Color(0.3, 1.0, 0.55, 2.2))
	var l := kit.omni(bay, top + Vector3(0, 0.6, 0), Color(0.3, 1.0, 0.55), 2.5, 16.0, 0.6)
	l.name = "EstuaryLight"
	var blink := root.create_tween().set_loops()
	blink.tween_property(l, "light_energy", 0.3, 0.2)
	blink.tween_interval(2.2)
	blink.tween_property(l, "light_energy", 2.5, 0.2)
	blink.tween_interval(0.8)
	b.neon_text(bay, "E-7", WardBuilder.NEON.green, top + Vector3(0, -2.0, 1.75), 0.0, 0.9)

# A long faint cone of light turning slowly about pivot, like a lighthouse beam through the rain
func _sweeping_beam(parent: Node3D, pivot: Vector3, col: Color, alpha: float) -> void:
	var spin := Node3D.new()
	spin.position = pivot
	parent.add_child(spin)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.3
	cone.bottom_radius = 4.0
	cone.height = 46.0
	cone.radial_segments = 10
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.disable_receive_shadows = true
	for side: float in [-1.0, 1.0]:
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation = Vector3(0, 0, side * PI * 0.5)
		beam.position = Vector3(side * 23.0, 0, 0)
		spin.add_child(beam)
	var turn := root.create_tween().set_loops()
	turn.tween_property(spin, "rotation:y", TAU, 14.0).from(0.0)

# Upper Halcyon's harbour boom: a line of orange floats across the estuary, lit amber, with a warning sign
func _build_boom(bay: Node3D) -> void:
	var z := PORT_Z + 1.0
	var k := 0
	while z < BREAKWATER_Z + 1.0:
		kit.M.add(DistrictKit.cyl(0.45, 0.45, 1.6, 8), DistrictKit.at(Vector3(BOOM_X, 0.15, z), Vector3(PI * 0.5, 0, 0)), kit.paint, Color(0.85, 0.35, 0.08))
		if k % 6 == 0:
			kit.M.add(DistrictKit.cyl(0.05, 0.05, 1.4, 4), DistrictKit.at(Vector3(BOOM_X, 1.0, z)), kit.metal, Color(0.1, 0.1, 0.1))
			kit.G.add(DistrictKit.ball(0.16, 6), DistrictKit.at(Vector3(BOOM_X, 1.8, z)), kit.glow, Color(1.0, 0.6, 0.15, 2.5))
		z += 2.0
		k += 1
	kit.M.add(ProcMesh.tube(PackedVector3Array([Vector3(BOOM_X, 0.2, PORT_Z + 1.0), Vector3(BOOM_X, 0.2, BREAKWATER_Z + 1.0)]), 0.05, 4), Transform3D.IDENTITY, kit.metal, Color(0.08, 0.08, 0.08))
	kit.M.add(ProcMesh.rounded_box(Vector3(3.0, 0.8, 6.0), 0.1), DistrictKit.at(Vector3(BOOM_X, 0.2, -8.0)), kit.paint, Color(0.85, 0.35, 0.08))
	b.neon_text(bay, "NO ENTRY", WardBuilder.NEON.red, Vector3(BOOM_X - 0.3, 3.2, -8.0), -PI / 2, 1.2, WardBuilder.NEON.red)
	b.neon_text(bay, "HALCYON HARBOUR AUTHORITY", WardBuilder.NEON.amber, Vector3(BOOM_X - 0.3, 2.0, -8.0), -PI / 2, 0.55)
	kit.omni(bay, Vector3(BOOM_X - 2.0, 3.0, -8.0), Color(1.0, 0.25, 0.2), 1.5, 9.0, 1.0).name = "BoomSign"

# Deck and bridge lights on a ship at anchor: a string of dots along its length, red and green at the ends
func _ship_lights(p: Vector3, yaw: float, length: float, height: float) -> void:
	var along := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	for k in 12:
		var q := p + along * (-length * 0.45 + k * length * 0.9 / 11.0) + Vector3(0, height * 0.55, 0)
		_far_dot(q, Color(1.0, 0.8, 0.5), 0.35)
	_far_dot(p + along * length * 0.35 + Vector3(0, height, 0), Color(1.0, 0.95, 0.85), 0.6)
	_far_dot(p - along * length * 0.48 + Vector3(0, height * 0.6, 0), Color(1.0, 0.1, 0.1), 0.5)
	_far_dot(p + along * length * 0.48 + Vector3(0, height * 0.6, 0), Color(0.1, 1.0, 0.3), 0.5)

# --- Upper Halcyon ---

var silhouette_material: ShaderMaterial

func _silhouette(model: Node3D) -> void:
	if silhouette_material == null:
		silhouette_material = ShaderMaterial.new()
		silhouette_material.shader = load("res://world/look/skyline/far_light.gdshader")
		silhouette_material.set_shader_parameter("solid", true)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = silhouette_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _far := ProcMesh.Merger.new()

func _far_lights() -> ShaderMaterial:
	if far_light_material == null:
		far_light_material = ShaderMaterial.new()
		far_light_material.shader = load("res://world/look/skyline/far_light.gdshader")
	return far_light_material

func _far_dot(p: Vector3, col: Color, r: float) -> void:
	_far.add(DistrictKit.ball(r, 6), DistrictKit.at(p), _far_lights(), col)

# Three rows of towers back from the water, with haze between them
const SKYLINE_LAYERS := [Vector2(320, 370), Vector2(390, 440), Vector2(460, 520)]
# The sun-lamp ring's centre, low enough to see from the water, with a gap in the near towers in front of it
const SUN_LAMP := Vector3(340, 80, -24)
const SUN_LAMP_GAP := 26.0  # The ring's radius and a little more

# Whether a tower's footprint reaches into the view of the sun-lamp ring from the water
static func blocks_sun_lamp(centre: Vector3, size: Vector3) -> bool:
	return centre.x - size.x * 0.5 < SUN_LAMP.x and absf(centre.z - SUN_LAMP.z) - size.z * 0.5 < SUN_LAMP_GAP

static func skyline_layer(x: float) -> int:
	return 0 if x < 380.0 else (1 if x < 455.0 else 2)

# The skyline's ordinary towers: [centre on the ground, size], spread over the three layers
static func skyline_towers(random: RandomNumberGenerator) -> Array:
	var towers := []  # [centre on the ground, size]
	for i in 150:
		var z := random.randf_range(-300, 280)
		var band: Vector2 = SKYLINE_LAYERS[i % SKYLINE_LAYERS.size()]
		var x := random.randf_range(band.x, band.y)
		var core := exp(-pow((z + 10.0) / 120.0, 2.0))  # Downtown, straight across from the Floodgate
		if random.randf() > 0.35 + core:
			continue  # Thinner toward the edges, so the skyline has gaps and doesn't wall off the bay
		var h := random.randf_range(14, 45) + core * random.randf_range(30, 160) * (1.0 - (x - 320) / 300.0)
		var size := Vector3(random.randf_range(10, 26), h, random.randf_range(10, 26))
		if blocks_sun_lamp(Vector3(x, 0, z), size):
			continue
		towers.append([Vector3(x, 0, z), size])
	return towers

# The dry city across the water: a MultiMesh of towers in the skyline shader, tallest in the middle, with a
# few giant signs, and the Halcyon Bridge strung with lights in front of it
func _build_skyline() -> void:
	skyline_material = ShaderMaterial.new()
	skyline_material.shader = load("res://world/look/skyline/skyline.gdshader")
	var towers := skyline_towers(rng)
	# Three spires downtown
	for spec: Array in [[Vector3(340, 0, -24), Vector3(26, 240, 26)], [Vector3(365, 0, 34), Vector3(22, 195, 22)], [Vector3(352, 0, -84), Vector3(20, 175, 24)]]:
		towers.append(spec)
		towers.append([spec[0] + Vector3(0, spec[1].y, 0), Vector3(spec[1].x * 0.45, 30, spec[1].z * 0.45)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = towers.size()
	var accents := [Color(1.0, 0.2, 0.6), Color(0.2, 0.85, 1.0), Color(0.7, 0.35, 1.0), Color(1.0, 0.6, 0.2)]
	for i in towers.size():
		var base: Vector3 = towers[i][0]
		var size: Vector3 = towers[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(size), base + Vector3(0, size.y * 0.5, 0)))
		mm.set_instance_color(i, accents[rng.randi() % accents.size()])
		mm.set_instance_custom_data(i, Color(rng.randf() * 100.0, rng.randf_range(0.1, 0.38), 0.0, 1.4 if rng.randf() < 0.3 else 0.0))
	var city := MultiMeshInstance3D.new()
	city.name = "UpperHalcyon"
	city.multimesh = mm
	city.material_override = skyline_material
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.custom_aabb = AABB(Vector3(300, -10, -320), Vector3(240, 300, 620))
	root.add_child(city)
	# Big signs on the spires, facing the ward
	var sign_spec := [["HALCYON", WardBuilder.NEON.pink, Vector3(326.0, 165, -24)], ["SUN LAMPS FOR ALL", WardBuilder.NEON.amber, Vector3(353.0, 125, 34)],
		["H-CORP", WardBuilder.NEON.cyan, Vector3(341.0, 140, -84)]]
	for spec: Array in sign_spec:
		# TextMesh tops out at font size 256, so the letters are scaled up instead, to read across the water
		var s := b.neon_text(city, spec[0], spec[1], spec[2], -PI / 2, 4.0)
		s.cast_light = false
		s.show_backboard = false
		s.glow_energy = WardBuilder.EMISSION_HERO
		s.scale = Vector3.ONE * 5.0
	# The Halcyon Bridge, low across the far side of the water: a deck, three pylons, and lights strung along it
	var bx := 300.0
	var deck_y := 22.0
	var dark := Color(0.03, 0.035, 0.05, 0.0)  # Alpha 0: structure, hazed like the skyline, not a light
	_far.add(ProcMesh.rounded_box(Vector3(4.0, 1.2, 600.0), 0.2), DistrictKit.at(Vector3(bx, deck_y, -10.0)), _far_lights(), dark)
	var pylons := [-200.0, -10.0, 180.0]
	for pz: float in pylons:
		_far.add(ProcMesh.rounded_box(Vector3(2.4, 90.0, 2.4), 0.2), DistrictKit.at(Vector3(bx, 45.0, pz)), _far_lights(), dark)
		_far_dot(Vector3(bx, 91.0, pz), Color(1.0, 0.1, 0.08), 1.2)
	for i in pylons.size() - 1:
		var a := Vector3(bx, 88.0, pylons[i])
		var e := Vector3(bx, 88.0, pylons[i + 1])
		var pts := ProcMesh.catenary(a, e, 56.0, 24)
		for k in range(1, pts.size() - 1):
			_far_dot(pts[k], Color(0.75, 0.9, 1.0), 0.5)
	var z := -300.0
	while z < 290.0:
		_far_dot(Vector3(bx - 2.6, deck_y + 1.2, z), Color(1.0, 0.75, 0.4), 0.45)
		z += 8.0
	_build_sun_lamp(city)
	# A searchlight off the middle spire, and two billboards on the spires' faces
	var beam := MeshInstance3D.new()
	beam.name = "Searchlight"
	var cone := CylinderMesh.new()
	cone.top_radius = 16.0
	cone.bottom_radius = 1.2
	cone.height = 260.0
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = _beam_mesh(cone)
	searchlight_material = ShaderMaterial.new()
	searchlight_material.shader = load("res://world/look/skyline/searchlight.gdshader")
	beam.material_override = searchlight_material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.custom_aabb = AABB(Vector3(-280, -10, -280), Vector3(560, 280, 560))
	beam.position = Vector3(365, 226, 34)
	root.add_child(beam)
	# The billboards stand on pylons in front of the near row, where no tower hides them
	for spec: Array in [[Vector3(314, 52, -118), Vector2(36, 22), 300], [Vector3(314, 44, 76), Vector2(30, 18), 301]]:
		var board := AdvertScreen.make(spec[1], spec[2], WardBuilder.NEON.amber, WardBuilder.NEON.pink, 0.8, true)
		board.position = spec[0]
		board.rotation.y = -PI / 2
		root.add_child(board)
		var foot: float = spec[0].y - spec[1].y * 0.5
		_far.add(ProcMesh.rounded_box(Vector3(2.0, foot, 2.0), 0.2), DistrictKit.at(Vector3(spec[0].x + 1.5, foot * 0.5, spec[0].z)), _far_lights(), dark)
		_far.add(ProcMesh.rounded_box(Vector3(1.0, spec[1].y + 1.0, spec[1].x + 1.0), 0.2), DistrictKit.at(spec[0] + Vector3(0.7, 0, 0)), _far_lights(), dark)
	var lights := Node3D.new()
	lights.name = "FarLights"
	root.add_child(lights)
	_far.commit(lights, "FarLights", false)

# The cone, moved so its narrow end sits at the origin and it reaches up +Y
static func _beam_mesh(cone: CylinderMesh) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(cone, 0, Transform3D(Basis.IDENTITY, Vector3(0, cone.height * 0.5, 0)))
	return st.commit()

# Halcyon's mark, the one shape the ward knows it by: a ring of sun lamps around its tallest spire
func _build_sun_lamp(city: Node3D) -> void:
	var tower := Node3D.new()
	tower.name = "SunLampTower"
	tower.position = SUN_LAMP + Vector3(0, -46, 0)
	city.add_child(tower)
	var parts := ProcMesh.Merger.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 21.0
	ring.outer_radius = 23.5
	ring.rings = 48
	parts.add(ring, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 46, 0)), _far_lights(), Color(1.0, 0.62, 0.22, 1.0))
	var disc := CylinderMesh.new()
	disc.top_radius = 19.0
	disc.bottom_radius = 19.0
	disc.height = 0.6
	disc.radial_segments = 32
	parts.add(disc, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.0, 46, 0)), _far_lights(), Color(0.35, 0.2, 0.08, 1.0))
	for k in 8:
		var a := TAU * k / 8.0
		_far_dot_on(parts, Vector3(-1.5, 46 + sin(a) * 22.2, cos(a) * 22.2), Color(1.0, 0.95, 0.8), 1.4)
	parts.commit(tower, "SunLamp", false)

func _far_dot_on(merger: ProcMesh.Merger, p: Vector3, col: Color, r: float) -> void:
	merger.add(DistrictKit.ball(r, 6), DistrictKit.at(p), _far_lights(), col)

# --- Life ---

func _build_life() -> void:
	var y := WardBuilder.QUAY_HEIGHT
	var r := WardBuilder.BASIN
	# People on the new quays: the cut's walkways, the basin, and a few dockers on the pier
	for k in 26:
		var p: Vector3
		var roll := rng.randf()
		if roll < 0.45:
			var west := rng.randf() < 0.5
			p = Vector3(rng.randf_range(WardBuilder.CUT.x - 4.5, WardBuilder.CUT.x - 1.2) if west else rng.randf_range(WardBuilder.CUT.y + 1.2, WardBuilder.CUT.y + 4.5), y, rng.randf_range(WardBuilder.FRONT + 1.0, 49.0))
		elif roll < 0.8:
			var side := rng.randi() % 3
			if side == 0:
				p = Vector3(rng.randf_range(-45, -41.2), y, rng.randf_range(57, 83))
			elif side == 1:
				p = Vector3(rng.randf_range(3.2, 7), y, rng.randf_range(57, 83))
			else:
				p = Vector3(rng.randf_range(-44, -28) if rng.randf() < 0.5 else rng.randf_range(-10, 6), y, rng.randf_range(51, 54.8))
		else:
			p = Vector3(rng.randf_range(100, 220), y, rng.randf_range(PORT_Z - 2.5, PORT_Z - 1.2))
		var pose: int = kit.pick([DistrictKit.Pose.STAND, DistrictKit.Pose.WALK, DistrictKit.Pose.STAND])
		kit.person(p, rng.randf() * TAU, kit.pick(DistrictKit.COATS), rng.randf() < 0.5, pose)
	for spec: Array in [[Vector3(-28, y, 52.0), PI * 0.1], [Vector3(-33.0, y, 52.5), -PI * 0.05], [Vector3(-8.0, y, 52.5), 0.2]]:
		kit.person(spec[0], spec[1], kit.pick(DistrictKit.COATS), false, DistrictKit.Pose.SIT)
	var bench := KenneyKit.spawn("retro-urban", "detail-bench", Color(0.55, 0.55, 0.58), false)
	bench.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.0), Vector3(-30.5, y, 52.0))
	root.add_child(bench)
	# Things on the water in the cut and the basin
	var placed := 0
	var tries := 0
	while placed < 40 and tries < 400:
		tries += 1
		var p := Vector3(rng.randf_range(WardBuilder.CUT.x + 0.3, WardBuilder.CUT.y - 0.3), 0.01, rng.randf_range(WardBuilder.CANAL_HALF + 1.0, r.position.y)) if rng.randf() < 0.5 \
			else Vector3(rng.randf_range(r.position.x + 0.3, r.end.x - 0.3), 0.01, rng.randf_range(r.position.y, r.end.y - 0.3))
		if not WardBuilder.in_channel(p, 0.2) or p.distance_to(WardBuilder.SPOTS.arcade) < 2.6:
			continue
		kit.debris(p)
		placed += 1
	for k in 12:
		var p := Vector3(rng.randf_range(r.position.x + 1.0, r.end.x - 1.0), 0.02, rng.randf_range(r.position.y + 1.0, r.end.y - 1.0))
		if p.distance_to(WardBuilder.SPOTS.arcade) > 2.4:
			kit.glow_stick(p)
	# Gulls' rubbish and kelp out on the estuary, thinner than in the canals
	for k in 40:
		var p := Vector3(rng.randf_range(94, BOOM_X - 2), 0.01, rng.randf_range(PORT_Z + 2, BREAKWATER_Z - 2))
		if WardBuilder.in_channel(p, 0.5) and p.distance_to(WardBuilder.SPOTS.estuary) > 3.0:
			kit.debris(p)
