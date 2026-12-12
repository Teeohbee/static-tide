class_name DistrictKit
extends RefCounted
# The ward's set dressing, built from the look-dev kit (lookdev/props): bevelled concrete towers with floor
# ledges, framed lit windows, balconies, AC units, drainpipes, roof tanks and shopfronts; cables strung with
# paper lanterns; quay lamps and railings. Everything small goes through two mergers, so thousands of parts
# become a handful of meshes: M for solid detail (casts shadows), G for glowing bits (doesn't).
#
# Buildings are built in a local frame: X runs along the facade, Y is up, +Z faces the water, and the facade
# sits on z = 0. Pass the frame that puts that into the world.

const LOOKDEV := "res://world/look/"  # The rain and neon look kit, first built in lookdev/
const NEON := {
	"pink": Color(1.0, 0.18, 0.62), "cyan": Color(0.15, 0.85, 1.0), "amber": Color(1.0, 0.62, 0.18),
	"green": Color(0.3, 1.0, 0.45), "violet": Color(0.62, 0.3, 1.0), "red": Color(1.0, 0.16, 0.2),
}
const WALLS := [
	Color(0.62, 0.6, 0.58), Color(0.55, 0.5, 0.48), Color(0.5, 0.55, 0.58), Color(0.6, 0.55, 0.5),
	Color(0.45, 0.48, 0.5), Color(0.58, 0.52, 0.55),
]
const ROOM_LIGHTS := [Color(1.0, 0.62, 0.32), Color(1.0, 0.7, 0.45), Color(1.0, 0.55, 0.3), Color(1.0, 0.62, 0.32), Color(0.5, 0.75, 1.0), Color(1.0, 0.4, 0.7)]

var rng := RandomNumberGenerator.new()
var concrete: Material
var concrete_far: Material
var pavers: Material
var water: Material
var metal: StandardMaterial3D
var paint: StandardMaterial3D
var kerb: StandardMaterial3D
var glow: ShaderMaterial
var glass: ShaderMaterial
var shop: ShaderMaterial
var M := ProcMesh.Merger.new()
var G := ProcMesh.Merger.new()
var lights: Array[Light3D] = []  # Every light the kit adds, so the ward can dim them by day
var shadowed_lamps := 0

func _init(seed_value := 2077) -> void:
	rng.seed = seed_value
	concrete = load(LOOKDEV + "surfaces/wet_concrete.tres")
	concrete_far = load(LOOKDEV + "surfaces/building_facade.tres")
	pavers = load(LOOKDEV + "surfaces/wet_pavers.tres")
	water = load(LOOKDEV + "water/canal_water.tres")
	metal = StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.6
	metal.roughness = 0.4
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.55
	kerb = StandardMaterial3D.new()
	kerb.vertex_color_use_as_albedo = true
	kerb.roughness = 0.35
	glow = ShaderMaterial.new()
	glow.shader = load(LOOKDEV + "props/glow_vcol.gdshader")
	glass = ShaderMaterial.new()
	glass.shader = load(LOOKDEV + "props/window_glass.gdshader")
	shop = ShaderMaterial.new()
	shop.shader = load(LOOKDEV + "surfaces/shopfront.gdshader")

func commit(parent: Node3D) -> void:
	var detail := Node3D.new()
	detail.name = "Detail"
	parent.add_child(detail)
	M.commit(detail, "Detail")
	var glowing := Node3D.new()
	glowing.name = "Glow"
	parent.add_child(glowing)
	G.commit(glowing, "Glow", false)

# --- Helpers ---

func pick(a: Array):
	return a[rng.randi() % a.size()]

static func cyl(r_top: float, r_bot: float, h: float, sides := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c

static func ball(r: float, seg := 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s

static func at(p: Vector3, rot := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scale), p)

func omni(parent: Node, pos: Vector3, col: Color, energy: float, range_m: float, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_m
	l.light_volumetric_fog_energy = fog
	l.position = pos
	parent.add_child(l)
	lights.append(l)
	return l

# A bevelled box in a frame: size is (along, up, out from the wall)
func fbox(f: Transform3D, size: Vector3, pos: Vector3, mat: Material, color: Color, r := 0.04, rot := Vector3.ZERO, merger: ProcMesh.Merger = null) -> void:
	(merger if merger else M).add(ProcMesh.rounded_box(size, r), f * Transform3D(Basis.from_euler(rot), pos), mat, color)

func fadd(f: Transform3D, mesh: Mesh, xf: Transform3D, mat: Material, color: Color, merger: ProcMesh.Merger = null) -> void:
	(merger if merger else M).add(mesh, f * xf, mat, color)

func ftube(f: Transform3D, pts: Array, radius: float, sides: int, mat: Material, color: Color) -> void:
	var world := PackedVector3Array()
	for p in pts:
		world.append(f * p)
	M.add(ProcMesh.tube(world, radius, sides), Transform3D.IDENTITY, mat, color)

# --- Buildings ---

# A tower whose facade is w wide, h tall and dp deep. Near ones get every detail; far ones only shader windows.
func building(parent: Node3D, f: Transform3D, w: float, h: float, dp: float, near: bool, with_shop := true) -> void:
	var tint: Color = pick(WALLS)
	var body := MeshInstance3D.new()
	body.mesh = ProcMesh.rounded_box(Vector3(w, h, dp), 0.18)
	body.material_override = concrete
	body.transform = f * at(Vector3(0, h * 0.5, -dp * 0.5))
	parent.add_child(body)
	_tint(body, tint)
	var top_h := 0.0
	if h > 12.0 and rng.randf() < 0.45:
		top_h = rng.randf_range(3.0, 6.0)
		var up := MeshInstance3D.new()
		up.mesh = ProcMesh.rounded_box(Vector3(w - 1.6, top_h, dp - 2.0), 0.15)
		up.material_override = concrete
		up.transform = f * at(Vector3(0, h + top_h * 0.5, -dp * 0.5 - 1.0))
		parent.add_child(up)
		_tint(up, tint * 0.9)
	var trim := Color(0.6, 0.6, 0.62) * tint
	var dark := Color(0.08, 0.085, 0.09)
	if not near:
		body.material_override = concrete_far
		body.set_instance_shader_parameter(&"seed", rng.randf() * 100.0)
		fbox(f, Vector3(w + 0.3, 0.4, 0.5), Vector3(0, h - 0.2, 0.2), paint, trim * 0.5, 0.06)
		return
	# Floors: a ledge, then a row of framed windows, some lit, with AC units, balconies and hoods
	var y := 3.8
	var cols := maxi(2, int(w / 1.9))
	var pitch := w / cols
	while y + 2.6 < h:
		fbox(f, Vector3(w + 0.05, 0.14, 0.32), Vector3(0, y - 0.15, 0.14), paint, trim * 0.6, 0.05)
		for c in cols:
			var wx := -w * 0.5 + pitch * (c + 0.5)
			var wy := y + 1.25
			var lit := rng.randf() < 0.42
			var room: Color = pick(ROOM_LIGHTS) * rng.randf_range(0.5, 1.1) if lit else Color(0, 0, 0)
			room.a = rng.randf()
			var q := QuadMesh.new()
			q.size = Vector2(1.05, 1.45)
			fadd(f, q, at(Vector3(wx, wy, 0.015)), glass, room)
			fbox(f, Vector3(1.3, 0.1, 0.16), Vector3(wx, wy + 0.78, 0.06), paint, dark, 0.02)
			fbox(f, Vector3(1.36, 0.07, 0.26), Vector3(wx, wy - 0.77, 0.11), paint, trim * 0.7, 0.02)
			for dx in [-0.58, 0.58]:
				fbox(f, Vector3(0.1, 1.5, 0.12), Vector3(wx + dx, wy, 0.05), paint, dark, 0.02)
			var roll := rng.randf()
			if roll < 0.18:
				_ac_unit(f, Vector3(wx + rng.randf_range(-0.3, 0.3), wy - 1.15, 0.3))
			elif roll < 0.28 and y > 4.0:
				_balcony(f, wx, y)
			elif roll < 0.36:
				fbox(f, Vector3(1.4, 0.04, 0.5), Vector3(wx, wy + 0.95, 0.25), metal, Color(0.25, 0.27, 0.3), 0.01, Vector3(0.35, 0, 0))
		y += 3.0
	# Cornice and parapet, drainpipes, a roof, a shop at street level
	fbox(f, Vector3(w + 0.35, 0.42, 0.55), Vector3(0, h - 0.25, 0.22), paint, trim * 0.55, 0.08)
	for e in [[Vector3(0.22, 0.7, dp), Vector3(w * 0.5 - 0.11, h + 0.35, -dp * 0.5)],
			[Vector3(0.22, 0.7, dp), Vector3(-w * 0.5 + 0.11, h + 0.35, -dp * 0.5)],
			[Vector3(w, 0.7, 0.22), Vector3(0, h + 0.35, -0.11)]]:
		fbox(f, e[0], e[1], paint, trim * 0.5, 0.05)
	_drainpipe(f, w * 0.5 - 0.35, h)
	if rng.randf() < 0.5:
		_drainpipe(f, -w * 0.5 + 0.35, h)
	_roof(f, h + top_h, w, dp)
	if with_shop:
		_shopfront(parent, f, w)

func _tint(mi: MeshInstance3D, c: Color) -> void:
	var src: ArrayMesh = mi.mesh
	var arr := src.surface_get_arrays(0)
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(c)
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = m

func _ac_unit(f: Transform3D, p: Vector3) -> void:
	var body := Color(0.55, 0.57, 0.58) * rng.randf_range(0.6, 1.0)
	fbox(f, Vector3(0.78, 0.5, 0.5), p, metal, body, 0.04)
	fadd(f, cyl(0.19, 0.19, 0.04, 12), at(p + Vector3(0.12, 0, 0.26), Vector3(PI * 0.5, 0, 0)), metal, Color(0.05, 0.05, 0.05))
	for dx in [-0.3, 0.3]:
		fbox(f, Vector3(0.05, 0.05, 0.45), p + Vector3(dx, -0.28, -0.05), metal, Color(0.1, 0.1, 0.1), 0.01)

func _balcony(f: Transform3D, wx: float, y: float) -> void:
	fbox(f, Vector3(1.7, 0.12, 0.95), Vector3(wx, y - 0.06, 0.47), paint, Color(0.35, 0.35, 0.37), 0.04)
	for dx in [-0.8, -0.4, 0.0, 0.4, 0.8]:
		fadd(f, cyl(0.015, 0.015, 0.9, 5), at(Vector3(wx + dx, y + 0.45, 0.9)), metal, Color(0.1, 0.1, 0.1))
	ftube(f, [Vector3(wx - 0.82, y + 0.9, 0.0), Vector3(wx - 0.82, y + 0.9, 0.9), Vector3(wx + 0.82, y + 0.9, 0.9), Vector3(wx + 0.82, y + 0.9, 0.0)], 0.02, 5, metal, Color(0.1, 0.1, 0.1))
	if rng.randf() < 0.6:
		var pp := Vector3(wx + rng.randf_range(-0.5, 0.5), y + 0.15, 0.7)
		fadd(f, cyl(0.13, 0.1, 0.25, 8), at(pp), paint, Color(0.45, 0.2, 0.12))
		fadd(f, ball(0.22, 6), at(pp + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), paint, Color(0.1, 0.25, 0.12))

func _drainpipe(f: Transform3D, x: float, h: float) -> void:
	var c := Color(0.18, 0.2, 0.2)
	ftube(f, [Vector3(x, 0.05, 0.14), Vector3(x, h - 0.4, 0.14), Vector3(x, h - 0.15, 0.35)], 0.065, 8, metal, c)
	var y := 1.5
	while y < h - 0.6:
		fbox(f, Vector3(0.18, 0.06, 0.18), Vector3(x, y, 0.1), metal, c * 0.7, 0.01)
		y += 2.4

func _roof(f: Transform3D, top: float, w: float, dp: float) -> void:
	if rng.randf() < 0.5:
		var p := Vector3(rng.randf_range(-w * 0.25, w * 0.25), top, -dp * 0.5 + rng.randf_range(-1.0, 1.5))
		var tank := Color(0.28, 0.2, 0.15) if rng.randf() < 0.5 else Color(0.25, 0.3, 0.32)
		for lx in [-0.6, 0.6]:
			for lz in [-0.6, 0.6]:
				fadd(f, cyl(0.05, 0.05, 1.2, 5), at(p + Vector3(lx, 0.6, lz)), metal, Color(0.1, 0.1, 0.1))
		fadd(f, cyl(0.95, 0.95, 1.7, 14), at(p + Vector3(0, 2.05, 0)), paint, tank)
		fadd(f, cyl(0.08, 1.0, 0.55, 14), at(p + Vector3(0, 3.18, 0)), paint, tank * 0.8)
	for k in rng.randi_range(1, 3):
		var p := Vector3(rng.randf_range(-w * 0.35, w * 0.35), top + 0.45, -dp * 0.5 + rng.randf_range(-2.0, 2.0))
		fbox(f, Vector3(1.0, 0.9, 1.2), p, metal, Color(0.3, 0.31, 0.33) * rng.randf_range(0.7, 1.1), 0.06)
	if rng.randf() < 0.45:
		var p := Vector3(rng.randf_range(-w * 0.3, w * 0.3), top, -dp * 0.5)
		var ah := rng.randf_range(3.0, 6.0)
		fadd(f, cyl(0.03, 0.06, ah, 5), at(p + Vector3(0, ah * 0.5, 0)), metal, Color(0.15, 0.15, 0.15))
		fadd(f, ball(0.07, 6), at(p + Vector3(0, ah + 0.05, 0)), glow, Color(1.0, 0.1, 0.1, 1.5), G)

func _shopfront(parent: Node3D, f: Transform3D, w: float) -> void:
	if rng.randf() > 0.75:
		return
	var sw := w * 0.55
	var sx := rng.randf_range(-0.6, 0.6)
	var dark := Color(0.06, 0.06, 0.07)
	var q := QuadMesh.new()
	q.size = Vector2(sw, 2.3)
	fadd(f, q, at(Vector3(sx, 1.3, 0.015)), shop, Color(rng.randf(), 1, 1))
	fbox(f, Vector3(sw + 0.4, 0.18, 0.2), Vector3(sx, 2.52, 0.08), paint, dark, 0.03)
	for dx in [-0.5, 0.5]:
		fbox(f, Vector3(0.2, 2.5, 0.22), Vector3(sx + dx * (sw + 0.2), 1.25, 0.08), paint, dark, 0.03)
	var cloth: Color = pick([Color(0.5, 0.08, 0.08), Color(0.08, 0.3, 0.32), Color(0.55, 0.45, 0.3), Color(0.12, 0.12, 0.15), Color(0.35, 0.1, 0.3)])
	var aw := sw + 1.2
	fbox(f, Vector3(aw, 0.05, 1.5), Vector3(sx, 2.95, 0.72), paint, cloth, 0.02, Vector3(0.32, 0, 0))
	fbox(f, Vector3(aw, 0.25, 0.03), Vector3(sx, 2.62, 1.43), paint, cloth * 0.8, 0.01)
	fbox(f, Vector3(aw - 0.1, 0.04, 0.04), Vector3(sx, 2.47, 1.4), glow, pick(NEON.values()), 0.01, Vector3.ZERO, G)
	var sign_c: Color = pick(NEON.values())
	fbox(f, Vector3(sw * 0.7, 0.6, 0.18), Vector3(sx, 3.45, 0.09), paint, dark, 0.04)
	fbox(f, Vector3(sw * 0.62, 0.45, 0.02), Vector3(sx, 3.45, 0.19), glow, Color(sign_c.r, sign_c.g, sign_c.b, 0.28), 0.01, Vector3.ZERO, G)
	var l := omni(parent, f * Vector3(sx, 1.7, 1.1), Color(1.0, 0.62, 0.35), 1.3, 5.0, 0.6)
	l.name = "Shop"
	var roll := rng.randf()
	if roll < 0.35:
		for k in rng.randi_range(2, 4):
			var crate: Color = Color(0.35, 0.22, 0.12) if rng.randf() < 0.5 else pick([Color(0.1, 0.3, 0.5), Color(0.5, 0.15, 0.1), Color(0.15, 0.4, 0.2)])
			fbox(f, Vector3(0.55, 0.4, 0.55), Vector3(sx + sw * 0.5 + 0.4 + (k % 2) * 0.6, 0.2 + (k / 2) * 0.4, 0.8), paint, crate, 0.03, Vector3(0, rng.randf() * 0.4, 0))
	elif roll < 0.6:
		var vx := sx - sw * 0.5 - 0.7
		fbox(f, Vector3(0.9, 1.9, 0.75), Vector3(vx, 0.95, 0.4), paint, pick([Color(0.6, 0.6, 0.62), Color(0.5, 0.08, 0.08), Color(0.1, 0.2, 0.45)]), 0.06)
		fbox(f, Vector3(0.7, 1.0, 0.02), Vector3(vx, 1.2, 0.79), glow, Color(0.75, 0.9, 1.0, 0.7), 0.01, Vector3.ZERO, G)

# --- Street furniture ---

# A cable between two points, sometimes strung with paper lanterns
func cable(parent: Node3D, a: Vector3, b: Vector3, lit := true) -> void:
	var pts := ProcMesh.catenary(a, b, rng.randf_range(0.6, 1.6), 16)
	M.add(ProcMesh.tube(pts, 0.018, 4), Transform3D.IDENTITY, metal, Color(0.03, 0.03, 0.03))
	if lit and rng.randf() < 0.6:
		var col: Color = pick([Color(1.0, 0.45, 0.2), Color(1.0, 0.2, 0.15), Color(1.0, 0.75, 0.4)])
		for k in range(2, pts.size() - 2, 2):
			var p := pts[k] + Vector3(0, -0.28, 0)
			M.add(cyl(0.004, 0.004, 0.2, 3), at(pts[k] + Vector3(0, -0.1, 0)), metal, Color(0.02, 0.02, 0.02))
			G.add(cyl(0.13, 0.13, 0.3, 8), at(p), glow, Color(col.r, col.g, col.b, 0.4))
			G.add(cyl(0.14, 0.14, 0.03, 8), at(p + Vector3(0, 0.16, 0)), glow, Color(0.1, 0.02, 0.0, 1.0))
		omni(parent, pts[pts.size() / 2] + Vector3(0, -0.4, 0), col, 1.2, 6.0, 1.5).name = "LanternString"

# A quay lamp at base, its arm reaching out over the water toward out_dir
func lamp(parent: Node3D, base: Vector3, out_dir: Vector3) -> void:
	var post := Color(0.05, 0.055, 0.06)
	M.add(cyl(0.12, 0.16, 0.4, 10), at(base + Vector3(0, 0.2, 0)), metal, post)
	M.add(cyl(0.05, 0.075, 4.1, 8), at(base + Vector3(0, 2.4, 0)), metal, post)
	var arc := PackedVector3Array()
	for k in 9:
		var t := float(k) / 8.0
		arc.append(base + out_dir * sin(t * PI * 0.5) * 0.9 + Vector3(0, 4.4 + cos(t * PI * 0.5) * 0.25 - 0.25 + 0.25, 0))
	M.add(ProcMesh.tube(arc, 0.035, 6), Transform3D.IDENTITY, metal, post)
	var head := base + out_dir * 0.95 + Vector3(0, 4.32, 0)
	M.add(ProcMesh.rounded_box(Vector3(0.4, 0.14, 0.4), 0.05), at(head), metal, post)
	G.add(ProcMesh.rounded_box(Vector3(0.3, 0.03, 0.3), 0.01), at(head + Vector3(0, -0.075, 0)), glow, Color(1.0, 0.62, 0.3, 1.3))
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.62, 0.32)
	spot.light_energy = 6.0
	spot.spot_range = 9.0
	spot.spot_angle = 52.0
	spot.spot_attenuation = 1.2
	spot.light_volumetric_fog_energy = 1.2
	spot.shadow_enabled = shadowed_lamps % 3 == 0
	shadowed_lamps += 1
	spot.position = head + Vector3(0, -0.1, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	parent.add_child(spot)
	lights.append(spot)

# A railing along a quay edge from a to b, posts every 1.6 m
func railing(a: Vector3, b: Vector3) -> void:
	var c := Color(0.12, 0.13, 0.14)
	var n := maxi(1, int(a.distance_to(b) / 1.6))
	for k in n + 1:
		M.add(cyl(0.025, 0.03, 1.0, 6), at(a.lerp(b, float(k) / n) + Vector3(0, 0.5, 0)), metal, c)
	for y in [1.0, 0.55]:
		M.add(ProcMesh.tube(PackedVector3Array([a + Vector3(0, y, 0), b + Vector3(0, y, 0)]), 0.025 if y > 0.9 else 0.015, 6), Transform3D.IDENTITY, metal, c)

func kerb_line(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var along := b - a
	var size := Vector3(absf(along.x) + 0.5, 0.16, absf(along.z) + 0.5)
	M.add(ProcMesh.rounded_box(size, 0.06), at(mid + Vector3(0, 0.08, 0)), kerb, Color(0.55, 0.55, 0.58))

func mooring_post(p: Vector3) -> void:
	M.add(cyl(0.11, 0.13, 2.2, 8), at(p), paint, Color(0.2, 0.13, 0.08))

# --- Kenney city blocks (CC0 kits in assets/kenney, see KenneyKit) ---

const K_SCALE := 7.5  # One city-kit storey (about 0.4 units) to about 3 m
const K_NEAR := ["building-a", "building-b", "building-c", "building-d", "building-e", "building-f", "building-g",
		"building-h", "building-i", "building-j", "building-k", "building-l", "building-m", "building-n"]
const K_TALL := ["building-skyscraper-a", "building-skyscraper-b", "building-skyscraper-c", "building-skyscraper-d", "building-skyscraper-e"]
const K_TINTS := [Color(0.62, 0.62, 0.72), Color(0.75, 0.6, 0.55), Color(0.52, 0.66, 0.7), Color(0.7, 0.68, 0.6),
		Color(0.58, 0.54, 0.7), Color(0.45, 0.47, 0.52)]
const SIGN_WORDS := ["BAR", "OPEN", "BAIT", "EEL", "SAKE", "TEA", "CAFE", "PAWN", "FISH", "LIVE", "CASH",
		"DATA", "FIX", "INK", "HOT", "BATH", "SOBA", "DIVE", "GIN", "ROOMS", "TAROT", "VHS", "WIRE"]
const SIGN_COLS := ["pink", "pink", "cyan", "cyan", "pink", "cyan", "amber", "red"]

# Places a Kenney model in a frame with its front (+Z) on the facade line, centred on x. Returns the node.
func kenney_place(parent: Node3D, f: Transform3D, kit: String, model: String, x: float, scale: float,
		tint: Color, windows := true, set_back := 0.0) -> Node3D:
	var ab := KenneyKit.bounds(kit, model)
	var n := KenneyKit.spawn(kit, model, tint, windows)
	n.transform = f * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale),
		Vector3(x - ab.get_center().x * scale, 0.0, -ab.end.z * scale - set_back))
	parent.add_child(n)
	return n

func kenney_width(model: String, scale := K_SCALE) -> float:
	return KenneyKit.bounds("city-commercial", model).size.x * scale

# A Kenney shop block on the quay, dressed for the street: drainpipe, AC units, a warm shop light, clutter,
# neon signs and sometimes steam from a vent
func kenney_building(parent: Node3D, f: Transform3D, model: String, x: float) -> void:
	var ab := KenneyKit.bounds("city-commercial", model)
	var w := ab.size.x * K_SCALE
	var h := ab.size.y * K_SCALE
	kenney_place(parent, f, "city-commercial", model, x, K_SCALE, pick(K_TINTS))
	_drainpipe(f, x + w * 0.5 - 0.4, h)
	for k in rng.randi_range(0, 3):
		_ac_unit(f, Vector3(x + rng.randf_range(-w * 0.4, w * 0.4), rng.randf_range(4.0, h - 1.5), 0.3))
	omni(parent, f * Vector3(x, 1.8, 1.2), Color(1.0, 0.62, 0.35), 1.2, 5.0, 0.6).name = "Shop"
	_street_prop(parent, f, x, w)
	street_signs(parent, f, x, w, h)
	if rng.randf() < 0.35:
		steam(parent, f * Vector3(x + rng.randf_range(-w * 0.4, w * 0.4), 0.05, rng.randf_range(0.4, 0.9)), 1.0)

# A tall Kenney tower set back behind the street front, for a second layer of skyline
func kenney_tower(parent: Node3D, f: Transform3D, x: float, set_back: float) -> float:
	var model: String = pick(K_TALL)
	var s := rng.randf_range(8.0, 11.0)
	kenney_place(parent, f, "city-commercial", model, x, s, pick(K_TINTS) * 0.8, true, set_back)
	return KenneyKit.bounds("city-commercial", model).size.x * s

func _street_prop(parent: Node3D, f: Transform3D, x: float, w: float) -> void:
	var roll := rng.randf()
	var item := ""
	if roll < 0.25:
		item = "detail-dumpster-closed" if rng.randf() < 0.5 else "detail-dumpster-open"
	elif roll < 0.45:
		item = "detail-bench"
	elif roll < 0.6:
		item = "pallet"
	elif roll < 0.7:
		item = "detail-barrier-type-a"
	if item == "":
		return
	var n := KenneyKit.spawn("retro-urban", item, Color(0.55, 0.55, 0.58), false)
	n.transform = f * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * 3.0),
		Vector3(x + rng.randf_range(-w * 0.35, w * 0.35), 0.0, rng.randf_range(0.6, 1.4)))
	parent.add_child(n)

# Neon on a shop front: projecting vertical signs on brackets, flat signs over the door, stacks of light boxes
func street_signs(parent: Node3D, f: Transform3D, x0: float, w: float, h: float) -> void:
	for k in rng.randi_range(2, 5):
		var x := x0 + rng.randf_range(-w * 0.42, w * 0.42)
		var word: String = pick(SIGN_WORDS)
		var col: String = pick(SIGN_COLS)
		var roll := rng.randf()
		if roll < 0.45:
			var y := rng.randf_range(3.4, minf(h - 1.5, 8.0))
			var out := rng.randf_range(0.6, 1.0)
			var s := NeonSign.new()
			s.text = "\n".join(word.split(""))
			s.color = NEON[col]
			s.frame_color = NEON["cyan" if col == "pink" else "pink"]
			s.show_frame = rng.randf() < 0.6
			s.font_size = 44
			s.glow_energy = 5.0
			s.cast_light = rng.randf() < 0.25
			s.light_range = 4.0
			s.light_energy = 1.2
			s.flicker = NeonSign.Flicker.BROKEN if rng.randf() < 0.15 else NeonSign.Flicker.HUM
			s.flicker_seed = rng.randi_range(0, 100)
			# Text faces along the street, so it reads from up and down the canal
			s.transform = f * Transform3D(Basis(Vector3.UP, PI * 0.5 if rng.randf() < 0.5 else -PI * 0.5), Vector3(x, y, out))
			parent.add_child(s)
			for dy in [-0.5, 0.5]:
				fbox(f, Vector3(0.05, 0.05, out + 0.1), Vector3(x, y + dy * word.length() * 0.35, out * 0.5), metal, Color(0.1, 0.1, 0.1), 0.01)
		elif roll < 0.75:
			var s := NeonSign.new()
			s.text = word
			s.color = NEON[col]
			s.show_frame = false
			s.font_size = 40
			s.glow_energy = 4.5
			s.cast_light = false
			s.flicker_seed = rng.randi_range(0, 100)
			s.transform = f * Transform3D(Basis.IDENTITY, Vector3(x, rng.randf_range(2.9, 3.6), 0.12))
			parent.add_child(s)
		else:
			var y := rng.randf_range(3.0, 5.5)
			for j in rng.randi_range(2, 4):
				var c: Color = NEON[pick(SIGN_COLS)]
				var bh := rng.randf_range(0.35, 0.6)
				fbox(f, Vector3(0.16, bh + 0.06, 0.55), Vector3(x, y, 0.45), paint, Color(0.04, 0.04, 0.05), 0.03)
				for side in [-1.0, 1.0]:
					fbox(f, Vector3(0.01, bh - 0.06, 0.46), Vector3(x + side * 0.085, y, 0.45), glow, Color(c.r, c.g, c.b, 0.35), 0.005, Vector3.ZERO, G)
				y += bh + 0.12

var _steam_mat: ShaderMaterial
func steam(parent: Node3D, pos: Vector3, size: float) -> void:
	if _steam_mat == null:
		_steam_mat = ShaderMaterial.new()
		_steam_mat.shader = load(LOOKDEV + "props/steam.gdshader")
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 3.5
	p.preprocess = 3.5
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 8, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.35 * size
	pm.initial_velocity_max = 0.7 * size
	pm.gravity = Vector3(0.15, 0.05, 0.05)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.15 * size
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _steam_mat
	p.draw_pass_1 = q
	p.position = pos
	parent.add_child(p)

# --- People ---

enum Pose { STAND, WALK, LEAN, SIT }
const COATS := [Color(0.08, 0.08, 0.1), Color(0.15, 0.1, 0.08), Color(0.06, 0.1, 0.12), Color(0.2, 0.05, 0.06), Color(0.12, 0.12, 0.1)]

# A low-poly person standing at p (feet), facing -Z turned by yaw: legs, tapered coat, arms, head, and maybe a
# hat, a bag or an umbrella (some with a glowing shaft)
func person(p: Vector3, yaw: float, coat: Color, umbrella: bool, pose := Pose.STAND) -> void:
	var b := Basis(Vector3.UP, yaw)
	var sc := rng.randf_range(0.9, 1.08)
	var tilt := Basis(Vector3.RIGHT, -0.18) if pose == Pose.LEAN else Basis.IDENTITY
	var on := func(off: Vector3) -> Vector3: return p + b * (tilt * (off * sc))
	var trousers := Color(0.04, 0.04, 0.05) if rng.randf() < 0.7 else Color(0.1, 0.09, 0.12)
	var skin: Color = pick([Color(0.55, 0.38, 0.28), Color(0.4, 0.27, 0.2), Color(0.7, 0.52, 0.4), Color(0.28, 0.18, 0.13)])
	var hip_y := 0.45 if pose == Pose.SIT else 0.82
	for side_l in [-1.0, 1.0]:
		var hip: Vector3 = on.call(Vector3(side_l * 0.09, hip_y, 0))
		var foot: Vector3
		match pose:
			Pose.WALK:
				foot = on.call(Vector3(side_l * 0.1, 0.04, side_l * 0.22))
			Pose.SIT:
				foot = on.call(Vector3(side_l * 0.1, 0.04, -0.45))
			_:
				foot = on.call(Vector3(side_l * 0.11, 0.04, 0))
		var knee: Vector3 = (hip + foot) * 0.5 + b * Vector3(0, 0.02, -0.06)
		if pose == Pose.SIT:
			knee = on.call(Vector3(side_l * 0.1, hip_y + 0.02, -0.42))
		M.add(ProcMesh.tube(PackedVector3Array([hip, knee, foot]), 0.055 * sc, 5), Transform3D.IDENTITY, paint, trousers)
		M.add(ProcMesh.rounded_box(Vector3(0.1, 0.07, 0.22) * sc, 0.02), Transform3D(b, foot + b * Vector3(0, 0, -0.05)), paint, Color(0.03, 0.03, 0.03))
	var waist_y := hip_y + 0.05
	M.add(cyl(0.19 * sc, 0.25 * sc, 0.7 * sc, 8), Transform3D(b * tilt, on.call(Vector3(0, waist_y + 0.3, 0))), paint, coat)
	M.add(ball(0.21 * sc, 8), Transform3D((b * tilt).scaled(Vector3(1.15, 0.55, 0.8)), on.call(Vector3(0, waist_y + 0.66, 0))), paint, coat)
	var scarf: Color = pick([coat * 0.7, Color(0.5, 0.08, 0.1), Color(0.08, 0.3, 0.32), Color(0.45, 0.4, 0.3)])
	M.add(cyl(0.09 * sc, 0.12 * sc, 0.1 * sc, 8), Transform3D(b * tilt, on.call(Vector3(0, waist_y + 0.78, 0))), paint, scarf)
	var head: Vector3 = on.call(Vector3(0, waist_y + 0.93, 0))
	M.add(ball(0.105 * sc, 8), at(head), paint, skin)
	var hat_roll := rng.randf()
	if hat_roll < 0.35:
		M.add(cyl(0.17 * sc, 0.17 * sc, 0.015, 12), at(head + Vector3(0, 0.07 * sc, 0)), paint, Color(0.05, 0.05, 0.06))
		M.add(cyl(0.085 * sc, 0.1 * sc, 0.12 * sc, 10), at(head + Vector3(0, 0.13 * sc, 0)), paint, Color(0.05, 0.05, 0.06))
	elif hat_roll < 0.6:
		M.add(ball(0.13 * sc, 8), Transform3D(b.scaled(Vector3(1, 1.05, 1.1)), head + b * Vector3(0, 0.02, 0.03)), paint, coat * 0.85)
	var shoulder_y := waist_y + 0.62
	for side_a in [-1.0, 1.0]:
		var sh: Vector3 = on.call(Vector3(side_a * 0.24, shoulder_y, 0))
		var hand: Vector3
		if umbrella and side_a > 0.0:
			hand = on.call(Vector3(0.12, shoulder_y + 0.05, -0.2))
		elif pose == Pose.LEAN:
			hand = on.call(Vector3(side_a * 0.25, shoulder_y - 0.25, -0.4))
		elif pose == Pose.WALK:
			hand = on.call(Vector3(side_a * 0.27, shoulder_y - 0.55, -side_a * 0.15))
		else:
			hand = on.call(Vector3(side_a * 0.27, shoulder_y - 0.58, 0.02))
		var elbow: Vector3 = (sh + hand) * 0.5 + b * Vector3(side_a * 0.05, -0.05, 0.05)
		M.add(ProcMesh.tube(PackedVector3Array([sh, elbow, hand]), 0.048 * sc, 5), Transform3D.IDENTITY, paint, coat * 0.9)
		M.add(ball(0.04 * sc, 6), at(hand), paint, skin)
		if side_a < 0.0 and not umbrella and rng.randf() < 0.45 and pose != Pose.SIT:
			var bag: Color = pick([Color(0.3, 0.18, 0.1), Color(0.08, 0.08, 0.08), Color(0.5, 0.45, 0.4)])
			M.add(ProcMesh.rounded_box(Vector3(0.08, 0.26, 0.3) * sc, 0.02), Transform3D(b, hand + Vector3(0, -0.16, 0)), paint, bag)
	if umbrella:
		var grip: Vector3 = on.call(Vector3(0.12, shoulder_y + 0.05, -0.2))
		var top := grip + Vector3(0, 0.75, 0)
		var canopy: Color = pick([Color(0.05, 0.05, 0.07), Color(0.05, 0.05, 0.07), Color(0.3, 0.04, 0.08), Color(0.6, 0.6, 0.65)])
		M.add(cyl(0.02, 0.62, 0.24, 12), at(top), paint, canopy)
		var shaft := PackedVector3Array([grip, top])
		if rng.randf() < 0.4:
			var gc: Color = NEON["cyan"] if rng.randf() < 0.5 else NEON["pink"]
			G.add(ProcMesh.tube(shaft, 0.016, 4), Transform3D.IDENTITY, glow, Color(gc.r, gc.g, gc.b, 1.4))
			G.add(cyl(0.6, 0.6, 0.015, 16), at(top + Vector3(0, -0.12, 0)), glow, Color(gc.r, gc.g, gc.b, 0.35))
		else:
			M.add(ProcMesh.tube(shaft, 0.012, 4), Transform3D.IDENTITY, metal, Color(0.1, 0.1, 0.1))

# --- On the water ---

# Rubbish caught along the walls and drifting mid-channel, at water level wy
func debris(p: Vector3) -> void:
	var rot := Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
	var roll := rng.randf()
	if roll < 0.35:
		M.add(ProcMesh.rounded_box(Vector3(rng.randf_range(0.6, 1.4), 0.06, 0.14), 0.01), at(p, rot), paint, Color(0.25, 0.17, 0.1))
	elif roll < 0.6:
		M.add(cyl(0.035, 0.035, 0.12, 6), at(p, Vector3(PI * 0.5, rot.y, 0)), metal, pick([Color(0.6, 0.1, 0.1), Color(0.7, 0.7, 0.72), Color(0.1, 0.4, 0.2)]))
	elif roll < 0.8:
		M.add(ProcMesh.rounded_box(Vector3(0.3, 0.12, 0.25), 0.02), at(p, rot), paint, Color(0.55, 0.5, 0.42))
	else:
		M.add(ball(0.09, 6), at(p, rot, Vector3(1, 0.6, 1)), paint, Color(0.08, 0.08, 0.09))

func glow_stick(p: Vector3) -> void:
	var gc: Color = NEON["cyan"] if rng.randf() < 0.5 else NEON["pink"]
	G.add(cyl(0.018, 0.018, 0.18, 5), at(p, Vector3(PI * 0.5, rng.randf() * TAU, 0)), glow, Color(gc.r, gc.g, gc.b, 1.6))

func candle_lantern(p: Vector3) -> void:
	M.add(ProcMesh.rounded_box(Vector3(0.24, 0.04, 0.24), 0.01), at(p), paint, Color(0.3, 0.2, 0.12))
	G.add(ProcMesh.rounded_box(Vector3(0.2, 0.22, 0.2), 0.01), at(p + Vector3(0, 0.13, 0)), glow, Color(1.0, 0.62, 0.3, 0.7))

# A Kenney watercraft model floating at p (its keel a little under the surface), turned by yaw
func boat(parent: Node3D, model: String, p: Vector3, yaw: float, scale := 1.0) -> Node3D:
	var n := KenneyKit.spawn("watercraft", model, Color(0.65, 0.6, 0.56), false)
	n.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), p)
	parent.add_child(n)
	return n
