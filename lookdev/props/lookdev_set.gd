@tool
extends Node3D
## Builds the look-dev canal set in code when the scene loads: bevelled
## buildings with real window frames, balconies, AC units, drainpipes, rooftop
## tanks, cables with lanterns across the canal, railings, street clutter and
## the barge. Parts are merged per material so the whole set is a few dozen
## draw calls. Nothing is saved into the scene file; edit this script instead.

const D := "res://lookdev/"
const K := "res://world/look/"  # The look kit the game uses: environment, rain, surfaces, water, neon, props
const NEON := {
	"pink": Color(1.0, 0.12, 0.55),
	"cyan": Color(0.1, 0.85, 1.0),
	"amber": Color(1.0, 0.5, 0.08),
	"violet": Color(0.6, 0.25, 1.0),
	"green": Color(0.2, 1.0, 0.5),
	"red": Color(1.0, 0.08, 0.12),
}
## Muted wall tints multiplied over the concrete shader.
const WALLS := [
	Color(1.0, 1.0, 1.0), Color(1.3, 1.05, 0.9), Color(0.85, 1.1, 1.15), Color(1.25, 0.85, 0.75),
	Color(0.9, 0.95, 1.3), Color(1.2, 1.15, 1.0), Color(0.75, 0.8, 0.85),
]
const ROOM_LIGHTS := [Color(1.0, 0.62, 0.32), Color(1.0, 0.7, 0.45), Color(1.0, 0.55, 0.3), Color(1.0, 0.62, 0.32), Color(0.5, 0.75, 1.0), Color(1.0, 0.4, 0.7)]

@export var seed := 7
## Use the Kenney CC0 kits (assets/kenney) for buildings, boats and props.
## Off falls back to the procedural buildings and barge.
@export var use_kenney := true
@export var rebuild := false:
	set(v):
		if v and is_inside_tree():
			_build()

var rng := RandomNumberGenerator.new()
var concrete: Material
var concrete_far: Material
var pavers: Material
var water: Material
var metal: StandardMaterial3D
var paint: StandardMaterial3D
var glow: ShaderMaterial
var glass: ShaderMaterial
var shop: ShaderMaterial

var M: ProcMesh.Merger      # static detail with shadows
var G: ProcMesh.Merger      # emissive bits, no shadows


func _ready() -> void:
	_build()


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	rng.seed = seed
	_make_materials()
	M = ProcMesh.Merger.new()
	G = ProcMesh.Merger.new()
	_canal()
	var blocks := _node(self, "Buildings")
	var lights := _node(self, "Lights")
	for side: float in [-1.0, 1.0]:
		if use_kenney:
			_kenney_bank(side, blocks, lights)
		else:
			_bank(side, blocks, lights)
	if use_kenney:
		_kenney_skyline(blocks)
		_kenney_water_props()
		_canal_life(lights)
	else:
		_skyline(blocks)
	_cables(lights)
	_lamps()
	_bridge()
	_signs()
	if use_kenney:
		_kenney_barge()
	else:
		_barge()
	_crowd()
	for k in 4:
		var sd := -1.0 if k % 2 == 0 else 1.0
		_steam(Vector3(sd * rng.randf_range(5.5, 7.5), 0.05, 4.0 - k * 11.0), 1.0)
	_probe()
	M.commit(_node(self, "Detail"), "Detail")
	G.commit(_node(self, "Glow"), "Glow", false)


# --- materials ---------------------------------------------------------------

func _make_materials() -> void:
	concrete = load(K + "surfaces/wet_concrete.tres")
	concrete_far = load(K + "surfaces/building_facade.tres")
	pavers = load(K + "surfaces/wet_pavers.tres")
	water = load(K + "water/canal_water.tres")
	metal = StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.6
	metal.roughness = 0.4
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.55
	glow = ShaderMaterial.new()
	glow.shader = load(K + "props/glow_vcol.gdshader")
	glass = ShaderMaterial.new()
	glass.shader = load(K + "props/window_glass.gdshader")
	shop = ShaderMaterial.new()
	shop.shader = load(K + "surfaces/shopfront.gdshader")


# --- helpers -----------------------------------------------------------------

func _node(parent: Node, n: String) -> Node3D:
	var x := Node3D.new()
	x.name = n
	parent.add_child(x)
	return x


func _cyl(r_top: float, r_bot: float, h: float, sides := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


func _sphere(r: float, seg := 8) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	@warning_ignore("integer_division")
	s.rings = seg / 2
	return s


func _at(p: Vector3, rot := Vector3.ZERO, stretch := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(stretch), p)


func _pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


func _omni(parent: Node, pos: Vector3, col: Color, energy: float, rng_m: float, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.light_volumetric_fog_energy = fog
	l.position = pos
	parent.add_child(l)
	return l


# --- canal and walkways ------------------------------------------------------

func _canal() -> void:
	var wmi := MeshInstance3D.new()
	wmi.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.4, 140)
	wmi.mesh = plane
	wmi.material_override = water
	wmi.position = Vector3(0, -0.6, -40)
	add_child(wmi)
	for side: float in [-1.0, 1.0]:
		var walk := MeshInstance3D.new()
		walk.mesh = ProcMesh.rounded_box(Vector3(5, 3, 140), 0.06)
		walk.material_override = pavers
		walk.position = Vector3(side * 6.5, -1.5, -40)
		add_child(walk)
		var wall := MeshInstance3D.new()
		wall.mesh = ProcMesh.rounded_box(Vector3(0.3, 3.2, 140), 0.08)
		wall.material_override = concrete
		wall.position = Vector3(side * 4.1, -1.45, -40)
		add_child(wall)
		M.add_box(Vector3(0.5, 0.16, 140), Vector3(side * 4.2, 0.06, -40), concrete_kerb(), Color(0.55, 0.55, 0.58), 0.06)
		# railing: posts, top and mid rails
		var rail_x := side * 4.35
		var z := 19.0
		while z > -100.0:
			M.add(_cyl(0.025, 0.03, 1.0, 6), _at(Vector3(rail_x, 0.6, z)), metal, Color(0.12, 0.13, 0.14))
			z -= 1.6
		for y: float in [1.08, 0.6]:
			M.add(ProcMesh.tube(PackedVector3Array([Vector3(rail_x, y, 20), Vector3(rail_x, y, -100)]), 0.025 if y > 1.0 else 0.015, 6),
					Transform3D.IDENTITY, metal, Color(0.12, 0.13, 0.14))
		# wooden mooring piles and steps down to the water
		z = 10.0 - rng.randf() * 6.0
		while z > -70.0:
			for k in rng.randi_range(1, 3):
				M.add(_cyl(0.11, 0.13, 2.2, 8), _at(Vector3(side * (3.7 - k * 0.3), -0.3, z + k * 0.35)), paint, Color(0.2, 0.13, 0.08))
			z -= rng.randf_range(10.0, 18.0)
		for sz: float in [-7.0 * side - 4.0, -48.0 + side * 6.0]:
			for k in 5:
				M.add_box(Vector3(0.9, 0.18, 1.2), Vector3(side * (3.6 - 0.0), -0.08 - k * 0.14, sz - k * 0.35), concrete_kerb(), Color(0.5, 0.5, 0.52), 0.03)


var _kerb_mat: Material
func concrete_kerb() -> Material:
	if _kerb_mat == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.35
		_kerb_mat = m
	return _kerb_mat


# --- buildings ---------------------------------------------------------------

## Point in front of the facade line (|x| = 9) by d metres, toward the canal.
func _fx(side: float, d: float) -> float:
	return side * (9.0 - d)


func _bank(side: float, _blocks: Node3D, lights: Node3D) -> void:
	var z := 20.0
	while z > -100.0:
		var w := rng.randf_range(5.0, 10.0)
		var near := z > -60.0
		var h := rng.randf_range(8.0, 20.0) if near else rng.randf_range(16.0, 36.0)
		var dp := rng.randf_range(6.0, 9.0)
		var cz := z - w * 0.5
		_building(side, cz, w, h, dp, near, lights)
		z -= w + (rng.randf_range(1.2, 3.0) if rng.randf() < 0.3 else 0.0)


func _building(side: float, cz: float, w: float, h: float, dp: float, near: bool, lights: Node3D) -> void:
	var tint: Color = _pick(WALLS)
	var ry := -side * PI * 0.5 # rotation that turns +Z toward the canal
	var body := MeshInstance3D.new()
	body.mesh = ProcMesh.rounded_box(Vector3(dp, h, w), 0.18)
	body.material_override = concrete
	body.position = Vector3(side * (9.0 + dp * 0.5), h * 0.5, cz)
	add_child(body)
	_tint(body, tint)
	# stepped top
	var top_h := 0.0
	if h > 12.0 and rng.randf() < 0.45:
		top_h = rng.randf_range(3.0, 6.0)
		var up := MeshInstance3D.new()
		up.mesh = ProcMesh.rounded_box(Vector3(dp - 2.0, top_h, w - 1.6), 0.15)
		up.material_override = concrete
		up.position = Vector3(side * (9.0 + dp * 0.5 + 1.0), h + top_h * 0.5, cz)
		add_child(up)
		_tint(up, tint * 0.9)
	var trim := Color(0.6, 0.6, 0.62) * tint
	var dark := Color(0.08, 0.085, 0.09)

	if not near:
		# distant blocks: shader windows are enough, plus a cornice
		body.material_override = concrete_far
		body.set_instance_shader_parameter(&"seed", rng.randf() * 100.0)
		M.add_box(Vector3(0.5, 0.4, w + 0.3), Vector3(_fx(side, 0.2), h - 0.2, cz), paint, trim * 0.5, 0.06)
		return

	# floor ledges, window bays, balconies and AC units
	var floor_h := 3.0
	var y := 3.8
	var cols := maxi(2, int(w / 1.9))
	var pitch := w / cols
	while y + 2.6 < h:
		M.add_box(Vector3(0.32, 0.14, w + 0.05), Vector3(_fx(side, 0.14), y - 0.15, cz), paint, trim * 0.6, 0.05)
		for c in cols:
			var wz := cz + w * 0.5 - pitch * (c + 0.5)
			var wy := y + 1.25
			var lit := rng.randf() < 0.42
			var room: Color = _pick(ROOM_LIGHTS) * rng.randf_range(0.5, 1.1) if lit else Color(0.0, 0.0, 0.0)
			room.a = rng.randf()
			var q := QuadMesh.new()
			q.size = Vector2(1.05, 1.45)
			M.add(q, _at(Vector3(_fx(side, 0.015), wy, wz), Vector3(0, ry, 0)), glass, room)
			# frame: lintel, sill, jambs (protrude from the wall)
			M.add_box(Vector3(0.16, 0.1, 1.3), Vector3(_fx(side, 0.06), wy + 0.78, wz), paint, dark, 0.02)
			M.add_box(Vector3(0.26, 0.07, 1.36), Vector3(_fx(side, 0.11), wy - 0.77, wz), paint, trim * 0.7, 0.02)
			for dz: float in [-0.58, 0.58]:
				M.add_box(Vector3(0.12, 1.5, 0.1), Vector3(_fx(side, 0.05), wy, wz + dz), paint, dark, 0.02)
			var roll := rng.randf()
			if roll < 0.18:
				_ac_unit(side, Vector3(_fx(side, 0.3), wy - 1.15, wz + rng.randf_range(-0.3, 0.3)))
			elif roll < 0.28 and y > 4.0:
				_balcony(side, wz, y, ry)
			elif roll < 0.36:
				# little sheet-metal hood over the window
				M.add_box(Vector3(0.5, 0.04, 1.4), Vector3(_fx(side, 0.25), wy + 0.95, wz), metal, Color(0.25, 0.27, 0.3), 0.01, Vector3(0, 0, side * 0.35))
		y += floor_h
	# cornice and parapet
	M.add_box(Vector3(0.55, 0.42, w + 0.35), Vector3(_fx(side, 0.22), h - 0.25, cz), paint, trim * 0.55, 0.08)
	var bx := side * (9.0 + dp * 0.5)
	for e: Array in [[Vector3(dp, 0.7, 0.22), Vector3(bx, h + 0.35, cz + w * 0.5 - 0.11)],
			[Vector3(dp, 0.7, 0.22), Vector3(bx, h + 0.35, cz - w * 0.5 + 0.11)],
			[Vector3(0.22, 0.7, w), Vector3(side * 9.11, h + 0.35, cz)]]:
		M.add_box(e[0], e[1], paint, trim * 0.5, 0.05)
	_drainpipe(side, cz + w * 0.5 - 0.35, h)
	if rng.randf() < 0.5:
		_drainpipe(side, cz - w * 0.5 + 0.35, h)
	if rng.randf() < 0.4:
		M.add(ProcMesh.tube(PackedVector3Array([Vector3(_fx(side, 0.12), 3.3, cz + w * 0.5), Vector3(_fx(side, 0.12), 3.3, cz - w * 0.5)]), 0.06, 6),
				Transform3D.IDENTITY, metal, Color(0.3, 0.22, 0.16))
	_roof(side, bx, h + top_h, cz, dp, w)
	_shopfront(side, cz, w, ry, lights)


func _tint(mi: MeshInstance3D, c: Color) -> void:
	# per-building tint through vertex colour
	var src: ArrayMesh = mi.mesh
	var arr := src.surface_get_arrays(0)
	var cols := PackedColorArray()
	cols.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cols.fill(c)
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = m


func _ac_unit(side: float, p: Vector3) -> void:
	var body := Color(0.55, 0.57, 0.58) * rng.randf_range(0.6, 1.0)
	M.add_box(Vector3(0.5, 0.5, 0.78), p, metal, body, 0.04)
	# fan grille facing the canal
	M.add(_cyl(0.19, 0.19, 0.04, 12), _at(p + Vector3(-side * 0.26, 0, 0.12), Vector3(0, 0, PI * 0.5)), metal, Color(0.05, 0.05, 0.05))
	# brackets
	M.add_box(Vector3(0.45, 0.05, 0.05), p + Vector3(side * 0.05, -0.28, 0.3), metal, Color(0.1, 0.1, 0.1), 0.01)
	M.add_box(Vector3(0.45, 0.05, 0.05), p + Vector3(side * 0.05, -0.28, -0.3), metal, Color(0.1, 0.1, 0.1), 0.01)


func _balcony(side: float, wz: float, y: float, _ry: float) -> void:
	var slab_c := Color(0.35, 0.35, 0.37)
	M.add_box(Vector3(0.95, 0.12, 1.7), Vector3(_fx(side, 0.47), y - 0.06, wz), paint, slab_c, 0.04)
	var front := _fx(side, 0.9)
	for dz: float in [-0.8, -0.4, 0.0, 0.4, 0.8]:
		M.add(_cyl(0.015, 0.015, 0.9, 5), _at(Vector3(front, y + 0.45, wz + dz)), metal, Color(0.1, 0.1, 0.1))
	M.add(ProcMesh.tube(PackedVector3Array([Vector3(_fx(side, 0.0), y + 0.9, wz - 0.82), Vector3(front, y + 0.9, wz - 0.82),
			Vector3(front, y + 0.9, wz + 0.82), Vector3(_fx(side, 0.0), y + 0.9, wz + 0.82)]), 0.02, 5), Transform3D.IDENTITY, metal, Color(0.1, 0.1, 0.1))
	# a potted plant or a drying rack
	if rng.randf() < 0.6:
		var pp := Vector3(_fx(side, 0.7), y + 0.15, wz + rng.randf_range(-0.5, 0.5))
		M.add(_cyl(0.13, 0.1, 0.25, 8), _at(pp), paint, Color(0.45, 0.2, 0.12))
		M.add(_sphere(0.22, 6), _at(pp + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), paint, Color(0.1, 0.25, 0.12))


func _drainpipe(side: float, z: float, h: float) -> void:
	var x := _fx(side, 0.14)
	var c := Color(0.18, 0.2, 0.2)
	M.add(ProcMesh.tube(PackedVector3Array([Vector3(x, 0.05, z), Vector3(x, h - 0.4, z), Vector3(_fx(side, 0.35), h - 0.15, z)]), 0.065, 8),
			Transform3D.IDENTITY, metal, c)
	var y := 1.5
	while y < h - 0.6:
		M.add_box(Vector3(0.18, 0.06, 0.18), Vector3(x + side * 0.04, y, z), metal, c * 0.7, 0.01)
		y += 2.4


func _roof(side: float, bx: float, top: float, cz: float, dp: float, w: float) -> void:
	var gray := Color(0.3, 0.31, 0.33)
	if rng.randf() < 0.5:
		var p := Vector3(bx + side * rng.randf_range(-1.0, 1.5), top, cz + rng.randf_range(-w * 0.25, w * 0.25))
		var tank := Color(0.28, 0.2, 0.15) if rng.randf() < 0.5 else Color(0.25, 0.3, 0.32)
		for lx: float in [-0.6, 0.6]:
			for lz: float in [-0.6, 0.6]:
				M.add(_cyl(0.05, 0.05, 1.2, 5), _at(p + Vector3(lx, 0.6, lz)), metal, Color(0.1, 0.1, 0.1))
		M.add(_cyl(0.95, 0.95, 1.7, 14), _at(p + Vector3(0, 2.05, 0)), paint, tank)
		M.add(_cyl(0.08, 1.0, 0.55, 14), _at(p + Vector3(0, 3.18, 0)), paint, tank * 0.8)
		for ry: float in [1.5, 2.3]:
			M.add(_cyl(0.98, 0.98, 0.05, 14), _at(p + Vector3(0, ry, 0)), metal, Color(0.12, 0.12, 0.12))
	for k in rng.randi_range(1, 3):
		var p := Vector3(bx + side * rng.randf_range(-2.0, 2.0), top + 0.45, cz + rng.randf_range(-w * 0.35, w * 0.35))
		M.add_box(Vector3(1.2, 0.9, 1.0), p, metal, gray * rng.randf_range(0.7, 1.1), 0.06)
		M.add(_cyl(0.35, 0.35, 0.06, 12), _at(p + Vector3(0, 0.46, 0)), metal, Color(0.05, 0.05, 0.05))
	if rng.randf() < 0.45:
		var p := Vector3(bx + side * rng.randf_range(0.0, 2.0), top, cz + rng.randf_range(-w * 0.3, w * 0.3))
		var ah := rng.randf_range(3.0, 6.0)
		M.add(_cyl(0.03, 0.06, ah, 5), _at(p + Vector3(0, ah * 0.5, 0)), metal, Color(0.15, 0.15, 0.15))
		M.add(_cyl(0.01, 0.01, 1.4, 4), _at(p + Vector3(0, ah * 0.7, 0), Vector3(0, 0, PI * 0.5)), metal, Color(0.15, 0.15, 0.15))
		G.add(_sphere(0.07, 6), _at(p + Vector3(0, ah + 0.05, 0)), glow, Color(1.0, 0.1, 0.1, 1.5))
	if rng.randf() < 0.35:
		var p := Vector3(bx - side * dp * 0.3, top + 0.7, cz + rng.randf_range(-w * 0.3, w * 0.3))
		M.add(_cyl(0.6, 0.12, 0.22, 14), _at(p, Vector3(0.5, rng.randf() * TAU, 0.6)), metal, Color(0.6, 0.6, 0.62))


func _shopfront(side: float, cz: float, w: float, ry: float, lights: Node3D) -> void:
	if rng.randf() > 0.8:
		return
	var sw := w * 0.55
	var sz := cz + rng.randf_range(-0.6, 0.6)
	var dark := Color(0.06, 0.06, 0.07)
	var q := QuadMesh.new()
	q.size = Vector2(sw, 2.3)
	M.add(q, _at(Vector3(_fx(side, 0.015), 1.3, sz), Vector3(0, ry, 0)), shop, Color(rng.randf(), 1, 1))
	# frame, pillars, door
	M.add_box(Vector3(0.2, 0.18, sw + 0.4), Vector3(_fx(side, 0.08), 2.52, sz), paint, dark, 0.03)
	for dz: float in [-0.5, 0.5]:
		M.add_box(Vector3(0.22, 2.5, 0.2), Vector3(_fx(side, 0.08), 1.25, sz + dz * (sw + 0.2)), paint, dark, 0.03)
	var door_z := sz + (sw * 0.5 + 0.8) * (1.0 if rng.randf() < 0.5 else -1.0)
	if absf(door_z - cz) < w * 0.5 - 0.6:
		M.add_box(Vector3(0.08, 2.1, 0.95), Vector3(_fx(side, 0.0), 1.05, door_z), paint, Color(0.15, 0.1, 0.08), 0.02)
		G.add_box(Vector3(0.02, 0.1, 0.7), Vector3(_fx(side, 0.06), 2.25, door_z), glow, Color(1.0, 0.7, 0.4, 0.6), 0.01)
	# awning: tilted fabric with a valance and a neon strip under the lip
	var cloth: Color = _pick([Color(0.5, 0.08, 0.08), Color(0.08, 0.3, 0.32), Color(0.55, 0.45, 0.3), Color(0.12, 0.12, 0.15), Color(0.35, 0.1, 0.3)])
	var aw := sw + 1.2
	M.add_box(Vector3(1.5, 0.05, aw), Vector3(_fx(side, 0.72), 2.95, sz), paint, cloth, 0.02, Vector3(0, 0, side * 0.32))
	M.add_box(Vector3(0.03, 0.25, aw), Vector3(_fx(side, 1.43), 2.62, sz), paint, cloth * 0.8, 0.01)
	G.add_box(Vector3(0.04, 0.04, aw - 0.1), Vector3(_fx(side, 1.4), 2.47, sz), glow, _pick(NEON.values()), 0.01)
	# light-box sign over the awning
	var sign_c: Color = _pick(NEON.values())
	M.add_box(Vector3(0.18, 0.6, sw * 0.7), Vector3(_fx(side, 0.09), 3.45, sz), paint, dark, 0.04)
	G.add_box(Vector3(0.02, 0.45, sw * 0.62), Vector3(_fx(side, 0.19), 3.45, sz), glow, Color(sign_c.r, sign_c.g, sign_c.b, 0.28), 0.01)
	var l := _omni(lights, Vector3(_fx(side, 1.1), 1.7, sz), Color(1.0, 0.62, 0.35), 1.3, 5.0, 0.6)
	l.name = "Shop"
	# street clutter by the door
	var roll := rng.randf()
	var cx := _fx(side, rng.randf_range(0.5, 1.4))
	var cz2 := sz + rng.randf_range(-sw * 0.5, sw * 0.5)
	if roll < 0.35:
		for k in rng.randi_range(2, 4):
			var crate: Color = Color(0.35, 0.22, 0.12) if rng.randf() < 0.5 else _pick([Color(0.1, 0.3, 0.5), Color(0.5, 0.15, 0.1), Color(0.15, 0.4, 0.2)])
			@warning_ignore("integer_division")
			M.add_box(Vector3(0.55, 0.4, 0.55), Vector3(cx, 0.2 + (k / 2) * 0.4, cz2 + (k % 2) * 0.6), paint, crate, 0.03, Vector3(0, rng.randf() * 0.4, 0))
	elif roll < 0.6:
		# vending machine
		var vx := _fx(side, 0.4)
		M.add_box(Vector3(0.75, 1.9, 0.9), Vector3(vx, 0.95, cz2), paint, _pick([Color(0.6, 0.6, 0.62), Color(0.5, 0.08, 0.08), Color(0.1, 0.2, 0.45)]), 0.06)
		G.add_box(Vector3(0.02, 1.0, 0.7), Vector3(vx - side * 0.38, 1.2, cz2), glow, Color(0.75, 0.9, 1.0, 0.7), 0.01)
	elif roll < 0.8:
		for k in rng.randi_range(1, 3):
			M.add(_cyl(0.28, 0.28, 0.85, 12), _at(Vector3(cx, 0.43, cz2 + k * 0.62)), paint, _pick([Color(0.15, 0.25, 0.4), Color(0.45, 0.15, 0.08), Color(0.2, 0.2, 0.2)]))


func _skyline(blocks: Node3D) -> void:
	for t: Array in [[Vector3(14, 70, 12), Vector3(-4, 35, -125), 4.2], [Vector3(12, 55, 12), Vector3(14, 27.5, -115), 9.1], [Vector3(10, 45, 10), Vector3(-20, 22.5, -110), 2.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = ProcMesh.rounded_box(t[0], 0.3)
		mi.material_override = concrete_far
		mi.position = t[1]
		mi.set_instance_shader_parameter(&"seed", t[2])
		blocks.add_child(mi)
	G.add_box(Vector3(10, 5, 0.2), Vector3(-4, 40, -118.8), glow, Color(1.0, 0.15, 0.5, 0.8), 0.1)


func _cables(lights: Node3D) -> void:
	var z := 7.0
	var lantern_lights := 0
	while z > -60.0:
		var y1 := rng.randf_range(5.0, 11.0)
		var y2 := y1 + rng.randf_range(-1.5, 1.5)
		var a := Vector3(-8.95, y1, z)
		var b := Vector3(8.95, y2, z + rng.randf_range(-2.0, 2.0))
		var sag := rng.randf_range(0.6, 1.6)
		var pts := ProcMesh.catenary(a, b, sag, 16)
		M.add(ProcMesh.tube(pts, 0.018, 4), Transform3D.IDENTITY, metal, Color(0.03, 0.03, 0.03))
		if rng.randf() < 0.5:
			# string of paper lanterns
			var col: Color = _pick([Color(1.0, 0.45, 0.2), Color(1.0, 0.2, 0.15), Color(1.0, 0.75, 0.4)])
			for k in range(2, pts.size() - 2, 2):
				var p := pts[k] + Vector3(0, -0.28, 0)
				M.add(_cyl(0.004, 0.004, 0.2, 3), _at(pts[k] + Vector3(0, -0.1, 0)), metal, Color(0.02, 0.02, 0.02))
				G.add(_cyl(0.13, 0.13, 0.3, 8), _at(p), glow, Color(col.r, col.g, col.b, 0.55))
				G.add(_cyl(0.14, 0.14, 0.03, 8), _at(p + Vector3(0, 0.16, 0)), glow, Color(0.1, 0.02, 0.0, 1.0))
			if lantern_lights < 4:
				@warning_ignore("integer_division")
				_omni(lights, pts[pts.size() / 2] + Vector3(0, -0.4, 0), col, 1.2, 6.0, 1.5).name = "LanternString"
				lantern_lights += 1
		z -= rng.randf_range(3.0, 7.0)


func _lamps() -> void:
	var post := Color(0.05, 0.055, 0.06)
	for side: float in [-1.0, 1.0]:
		var lz := 6.0 if side < 0 else 0.0
		while lz > -60.0:
			var base := Vector3(side * 4.75, 0, lz)
			M.add(_cyl(0.12, 0.16, 0.4, 10), _at(base + Vector3(0, 0.2, 0)), metal, post)
			M.add(_cyl(0.05, 0.075, 4.1, 8), _at(base + Vector3(0, 2.4, 0)), metal, post)
			var arc := PackedVector3Array()
			for k in 9:
				var t := float(k) / 8.0
				arc.append(base + Vector3(-side * sin(t * PI * 0.5) * 0.9, 4.4 + cos(t * PI * 0.5) * 0.25 - 0.25 + 0.25, 0))
			M.add(ProcMesh.tube(arc, 0.035, 6), Transform3D.IDENTITY, metal, post)
			var head := base + Vector3(-side * 0.95, 4.32, 0)
			M.add_box(Vector3(0.5, 0.14, 0.3), head, metal, post, 0.05)
			G.add_box(Vector3(0.4, 0.03, 0.22), head + Vector3(0, -0.075, 0), glow, Color(1.0, 0.62, 0.3, 1.3), 0.01)
			var spot := SpotLight3D.new()
			spot.light_color = Color(1.0, 0.62, 0.32)
			spot.light_energy = 6.0
			spot.spot_range = 9.0
			spot.spot_angle = 52.0
			spot.spot_attenuation = 1.2
			spot.light_volumetric_fog_energy = 1.2
			spot.shadow_enabled = int(absf(lz)) % 3 == 0
			spot.position = head + Vector3(0, -0.1, 0)
			spot.rotation_degrees = Vector3(-90, 0, 0)
			add_child(spot)
			lz -= 13.0


func _bridge() -> void:
	var c := Color(0.45, 0.45, 0.47)
	M.add_box(Vector3(9.4, 0.5, 3.0), Vector3(0, 3.4, -30), concrete_kerb(), c, 0.08)
	# arched underside ribs
	for x: float in [-3.0, 0.0, 3.0]:
		M.add_box(Vector3(0.3, 0.5, 3.0), Vector3(x, 3.0, -30), concrete_kerb(), c * 0.8, 0.06)
	for zz: float in [-28.6, -31.4]:
		for x in range(-4, 5):
			M.add(_cyl(0.025, 0.025, 1.0, 5), _at(Vector3(x, 4.15, zz)), metal, Color(0.1, 0.1, 0.1))
		M.add(ProcMesh.tube(PackedVector3Array([Vector3(-4.7, 4.65, zz), Vector3(4.7, 4.65, zz)]), 0.035, 6), Transform3D.IDENTITY, metal, Color(0.1, 0.1, 0.1))
	G.add_box(Vector3(8.8, 0.05, 0.06), Vector3(0, 3.13, -28.6), glow, Color(0.1, 0.85, 1.0, 1.6), 0.01)
	var bl := _omni(self, Vector3(0, 2.6, -28.4), NEON.cyan, 2.0, 6.0, 2.0)
	bl.name = "UnderBridge"


func _signs() -> void:
	var L := PI * 0.5
	var R := -PI * 0.5
	_sign("TIDE BAR", "pink", "cyan", Vector3(-8.85, 4.6, -4.0), L)
	_sign("BAIT & TACKLE", "amber", "amber", Vector3(-8.85, 5.4, -16.5), L)
	_sign("NOODLES", "cyan", "pink", Vector3(8.85, 4.4, -9.0), R)
	_sign("LUCKY CATCH", "cyan", "pink", Vector3(8.85, 6.2, -24.0), R, 2)
	_sign("HOTEL", "red", "red", Vector3(-8.85, 11.0, -30.0), L, 1, 96)
	_sign("KARAOKE", "pink", "cyan", Vector3(8.85, 8.0, -44.0), R)
	_sign("B\nA\nI\nT", "cyan", "pink", Vector3(-8.0, 6.5, -1.0), 0.0, 1, 72)
	_sign("O\nP\nE\nN", "pink", "pink", Vector3(8.0, 5.5, -13.0), 0.0, 2, 64)
	_sign("R\nA\nM\nE\nN", "amber", "cyan", Vector3(-8.0, 7.5, -22.0), 0.0, 1, 72)
	_sign("2\n4\nH", "cyan", "cyan", Vector3(8.0, 6.5, -36.0), 0.0, 1, 72)
	_sign("STATIC TIDE", "pink", "cyan", Vector3(0, 4.15, -28.45), 0.0, 1, 48)
	# brackets holding the projecting signs off the wall
	for p: Vector3 in [Vector3(-8.0, 6.5, -1.0), Vector3(8.0, 5.5, -13.0), Vector3(-8.0, 7.5, -22.0), Vector3(8.0, 6.5, -36.0)]:
		var sx := signf(p.x)
		for dy: float in [-1.0, 1.0]:
			M.add_box(Vector3(1.0, 0.06, 0.06), Vector3(sx * 8.5, p.y + dy, p.z - 0.05), metal, Color(0.1, 0.1, 0.1), 0.01)
	# extra small blade signs for clutter
	for k in 14:
		var side := -1.0 if k % 2 == 0 else 1.0
		var z := 16.0 - k * 4.6 + rng.randf_range(-1.0, 1.0)
		var taken := [-4.0, -16.5, -30.0, -1.0, -22.0] if side < 0 else [-9.0, -24.0, -44.0, -13.0, -36.0]
		var clash := false
		for tz: float in taken:
			clash = clash or absf(z - tz) < 3.0
		if clash:
			continue
		var y := rng.randf_range(3.8, 9.0)
		var col: Color = _pick(NEON.values())
		var hgt := rng.randf_range(0.8, 2.0)
		M.add_box(Vector3(0.6, hgt + 0.1, 0.14), Vector3(side * 8.6, y, z), paint, Color(0.05, 0.05, 0.06), 0.04)
		for f: float in [-1.0, 1.0]:
			G.add_box(Vector3(0.5, hgt - 0.1, 0.01), Vector3(side * 8.6, y, z + f * 0.075), glow, Color(col.r, col.g, col.b, 0.3), 0.005)


func _sign(text: String, col: String, frame: String, pos: Vector3, rot_y: float, flicker := 1, size := 64) -> void:
	var s := NeonSign.new()
	s.text = text
	s.color = NEON[col]
	s.frame_color = NEON[frame]
	s.show_frame = frame != col
	s.flicker = flicker
	s.flicker_seed = rng.randi_range(0, 100)
	s.font_size = size
	s.position = pos
	s.rotation.y = rot_y
	add_child(s)


func _barge() -> void:
	var root := _node(self, "Barge")
	var p := Vector3(0, -0.6, 2.0)
	var hull_red := Color(0.5, 0.13, 0.08)
	M.add(ProcMesh.hull(5.4, 2.3, 0.9), _at(p + Vector3(0, 0.55, 0)), paint, hull_red)
	# waterline stripe and gunwale rub-rail
	var rail := PackedVector3Array()
	for k in 15:
		var t := float(k) / 14.0
		var z := 2.7 - t * 5.4
		var w := 1.15 * (1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 1.8) * 0.97)
		rail.append(p + Vector3(-w, 0.57 + pow(t, 3.0) * 0.31, z))
	var rail_r := PackedVector3Array()
	for v in rail:
		rail_r.append(Vector3(-v.x + 2.0 * p.x, v.y, v.z))
	rail_r.reverse()
	var loop := rail + rail_r
	M.add(ProcMesh.tube(loop, 0.06, 6), Transform3D.IDENTITY, paint, Color(0.15, 0.1, 0.07))
	# deck planks
	for k in 7:
		M.add_box(Vector3(0.28, 0.05, 4.2), p + Vector3(-0.84 + k * 0.28, 0.55, 0.4), paint, Color(0.45, 0.32, 0.2) * rng.randf_range(0.8, 1.1), 0.015)
	# cabin with a roof overhang, round windows and a door
	var cab := p + Vector3(0, 1.15, 1.25)
	M.add_box(Vector3(1.6, 1.15, 1.9), cab, paint, Color(0.2, 0.42, 0.45), 0.08)
	M.add_box(Vector3(1.85, 0.1, 2.2), cab + Vector3(0, 0.63, 0), paint, Color(0.85, 0.82, 0.75), 0.05)
	for sx: float in [-0.81, 0.81]:
		for dz: float in [-0.4, 0.4]:
			G.add(_cyl(0.13, 0.13, 0.03, 12), _at(cab + Vector3(sx, 0.1, dz), Vector3(0, 0, PI * 0.5)), glow, Color(1.0, 0.7, 0.4, 0.8))
			M.add(ProcMesh.tube(_ring(cab + Vector3(sx * 1.01, 0.1, dz), 0.15), 0.025, 5), Transform3D.IDENTITY, metal, Color(0.7, 0.55, 0.3))
	M.add_box(Vector3(0.7, 0.95, 0.05), cab + Vector3(0, -0.07, -0.96), paint, Color(0.35, 0.2, 0.12), 0.03)
	G.add_box(Vector3(0.4, 0.25, 0.02), cab + Vector3(0, 0.15, -0.99), glow, Color(1.0, 0.7, 0.4, 0.8), 0.01)
	# back of the cabin faces the camera: a lit window, shutters and a stern lamp
	G.add_box(Vector3(0.9, 0.4, 0.02), cab + Vector3(0, 0.15, 0.96), glow, Color(1.0, 0.68, 0.38, 0.22), 0.01)
	M.add_box(Vector3(1.05, 0.06, 0.06), cab + Vector3(0, 0.38, 0.97), paint, Color(0.15, 0.1, 0.07), 0.01)
	for sx: float in [-0.6, 0.6]:
		M.add_box(Vector3(0.28, 0.48, 0.04), cab + Vector3(sx, 0.15, 0.97), paint, Color(0.55, 0.2, 0.12), 0.01)
	G.add(_sphere(0.08, 8), _at(p + Vector3(-0.8, 1.0, 2.6)), glow, Color(1.0, 0.65, 0.3, 1.4))
	M.add(_cyl(0.02, 0.02, 0.45, 5), _at(p + Vector3(-0.8, 0.78, 2.6)), metal, Color(0.1, 0.1, 0.1))
	# stovepipe chimney
	var ch := cab + Vector3(0.5, 0.68, 0.5)
	M.add(_cyl(0.07, 0.07, 0.8, 8), _at(ch + Vector3(0, 0.4, 0)), metal, Color(0.15, 0.15, 0.15))
	M.add(_cyl(0.16, 0.1, 0.1, 8), _at(ch + Vector3(0, 0.85, 0)), metal, Color(0.15, 0.15, 0.15))
	# tyre fenders along both sides
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.12
	tyre.outer_radius = 0.24
	tyre.rings = 10
	tyre.ring_segments = 6
	for sx: float in [-1.0, 1.0]:
		for dz: float in [-1.2, 0.0, 1.2]:
			M.add(tyre, _at(p + Vector3(sx * 1.2, 0.3, dz), Vector3(0, 0, PI * 0.5)), paint, Color(0.05, 0.05, 0.05))
	# plants, a crate, a bucket and the rod
	for pp: Vector3 in [Vector3(-0.6, 0.72, -0.5), Vector3(0.65, 0.72, -1.2), Vector3(-0.55, 0.72, 0.1)]:
		M.add(_cyl(0.17, 0.12, 0.3, 8), _at(p + pp), paint, Color(0.55, 0.25, 0.12))
		M.add(_sphere(0.25, 6), _at(p + pp + Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.75, 1)), paint, Color(0.12, 0.3, 0.12))
	M.add_box(Vector3(0.5, 0.4, 0.5), p + Vector3(0.6, 0.78, -0.3), paint, Color(0.4, 0.27, 0.15), 0.03)
	M.add(_cyl(0.16, 0.13, 0.3, 10), _at(p + Vector3(0.2, 0.73, -1.6)), metal, Color(0.25, 0.45, 0.55))
	var rod := PackedVector3Array([p + Vector3(0.8, 0.7, -1.0), p + Vector3(1.6, 2.0, -2.8)])
	M.add(ProcMesh.tube(rod, 0.018, 5), Transform3D.IDENTITY, metal, Color(0.1, 0.1, 0.1))
	M.add(ProcMesh.tube(ProcMesh.catenary(rod[1], p + Vector3(2.1, 0.6, -3.6), 0.2, 6), 0.003, 3), Transform3D.IDENTITY, metal, Color(0.8, 0.8, 0.8))
	# bow mast with a lantern, and string lights back to the chimney
	var mast := p + Vector3(0, 0.6, -2.25)
	M.add(_cyl(0.035, 0.045, 1.6, 6), _at(mast + Vector3(0, 0.8, 0)), metal, Color(0.15, 0.12, 0.1))
	G.add(_sphere(0.11, 8), _at(mast + Vector3(0, 1.5, 0)), glow, Color(1.0, 0.65, 0.3, 1.6))
	var string := ProcMesh.catenary(mast + Vector3(0, 1.6, 0), ch + Vector3(0, 0.85, 0), 0.35, 12)
	M.add(ProcMesh.tube(string, 0.006, 3), Transform3D.IDENTITY, metal, Color(0.02, 0.02, 0.02))
	for k in range(1, string.size() - 1):
		var bc: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.35, 0.3), Color(0.5, 0.9, 0.8)][k % 3]
		G.add(_sphere(0.045, 6), _at(string[k] + Vector3(0, -0.05, 0)), glow, Color(bc.r, bc.g, bc.b, 1.2))
	var lantern := _omni(root, mast + Vector3(0, 1.45, 0), Color(1.0, 0.62, 0.3), 1.8, 5.0, 1.5)
	lantern.shadow_enabled = true
	_omni(root, p + Vector3(1.2, 3.2, 3.0), Color(1.0, 0.72, 0.5), 1.6, 5.5, 0.3).name = "Fill"


func _ring(c: Vector3, r: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in 13:
		var a := TAU * k / 12.0
		pts.append(c + Vector3(0, sin(a) * r, cos(a) * r))
	return pts


func _probe() -> void:
	var probe := ReflectionProbe.new()
	probe.size = Vector3(20, 24, 100)
	probe.position = Vector3(0, 6, -25)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	add_child(probe)


# --- Kenney CC0 kits -----------------------------------------------------------

const K_SCALE := 7.5 # city kit storey (~0.4 units) to ~3 m
const K_NEAR := ["building-a", "building-b", "building-c", "building-d", "building-e", "building-f", "building-g",
		"building-h", "building-i", "building-j", "building-k", "building-l", "building-m", "building-n"]
const K_TALL := ["building-skyscraper-a", "building-skyscraper-b", "building-skyscraper-c", "building-skyscraper-d", "building-skyscraper-e"]
const K_TINTS := [Color(0.62, 0.62, 0.72), Color(0.75, 0.6, 0.55), Color(0.52, 0.66, 0.7), Color(0.7, 0.68, 0.6),
		Color(0.58, 0.54, 0.7), Color(0.45, 0.47, 0.52)]


## Place a Kenney model with its front (+Z) facing the canal and its face on |x| = facade.
func _kenney_front(kit: String, model: String, side: float, cz: float, model_scale: float, facade := 9.0, tint := Color(0.45, 0.45, 0.5)) -> Node3D:
	var ab := KenneyKit.bounds(kit, model)
	var n := KenneyKit.spawn(kit, model, tint)
	n.scale = Vector3.ONE * model_scale
	n.rotation.y = PI * 0.5 if side < 0.0 else -PI * 0.5
	var cx := ab.get_center().x
	n.position = Vector3(side * (facade + ab.end.z * model_scale), 0.0, cz + (cx * model_scale if side < 0.0 else -cx * model_scale))
	add_child(n)
	return n


func _kenney_bank(side: float, _blocks: Node3D, lights: Node3D) -> void:
	var z := 20.0
	while z > -100.0:
		var near := z > -60.0
		var model: String = _pick(K_NEAR) if near else _pick(K_TALL)
		var ab := KenneyKit.bounds("city-commercial", model)
		var w := ab.size.x * K_SCALE
		var cz := z - w * 0.5
		_kenney_front("city-commercial", model, side, cz, K_SCALE, 9.0, _pick(K_TINTS))
		if near:
			var h := ab.size.y * K_SCALE
			_drainpipe(side, cz + w * 0.5 - 0.4, h)
			for k in rng.randi_range(0, 3):
				_ac_unit(side, Vector3(_fx(side, 0.3), rng.randf_range(4.0, h - 1.5), cz + rng.randf_range(-w * 0.4, w * 0.4)))
			_omni(lights, Vector3(_fx(side, 1.2), 1.8, cz), Color(1.0, 0.62, 0.35), 1.2, 5.0, 0.6).name = "Shop"
			_kenney_street_props(side, cz, w)
			_street_signs(side, cz, w, h)
			if rng.randf() < 0.35:
				_steam(Vector3(_fx(side, rng.randf_range(0.4, 0.9)), 0.05, cz + rng.randf_range(-w * 0.4, w * 0.4)), 1.0)
		z -= w + (rng.randf_range(0.8, 2.0) if rng.randf() < 0.3 else 0.0)


func _kenney_street_props(side: float, cz: float, w: float) -> void:
	var roll := rng.randf()
	var x := _fx(side, rng.randf_range(0.6, 1.6))
	var z := cz + rng.randf_range(-w * 0.35, w * 0.35)
	var face := PI * 0.5 if side < 0.0 else -PI * 0.5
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
	n.scale = Vector3.ONE * 3.0
	n.rotation.y = face + rng.randf_range(-0.2, 0.2)
	n.position = Vector3(x, 0.0, z)
	add_child(n)


func _kenney_skyline(_blocks: Node3D) -> void:
	# a back row of towers above the canal-front buildings
	for side: float in [-1.0, 1.0]:
		var z := 10.0
		while z > -110.0:
			var model: String = _pick(K_TALL)
			var s := rng.randf_range(8.0, 11.0)
			_kenney_front("city-commercial", model, side, z, s, rng.randf_range(20.0, 28.0), _pick(K_TINTS) * 0.8)
			z -= KenneyKit.bounds("city-commercial", model).size.x * s + rng.randf_range(2.0, 8.0)
	for t: Array in [[Vector3(-4, 0, -125), 14.0], [Vector3(14, 0, -118), 12.0], [Vector3(-18, 0, -112), 11.0]]:
		var n := KenneyKit.spawn("city-commercial", _pick(K_TALL), Color(0.35, 0.35, 0.42))
		n.scale = Vector3.ONE * t[1]
		n.position = t[0]
		add_child(n)
	G.add_box(Vector3(10, 5, 0.2), Vector3(-4, 40, -115.5), glow, Color(1.0, 0.15, 0.5, 0.8), 0.1)


func _kenney_water_props() -> void:
	# moored rowing boats and a small fishing boat along the walls, buoys mid-canal
	for b: Array in [[-1.0, -7.0, "boat-row-small"], [1.0, -19.0, "boat-row-large"], [-1.0, -26.0, "boat-fishing-small"], [1.0, -41.0, "boat-row-small"]]:
		var n := KenneyKit.spawn("watercraft", b[2], Color(0.7, 0.65, 0.6), false)
		var ab := KenneyKit.bounds("watercraft", b[2])
		var sc := 1.0
		n.scale = Vector3.ONE * sc
		n.rotation.y = rng.randf_range(-0.08, 0.08)
		n.position = Vector3(b[0] * (3.9 - ab.size.x * 0.5 * sc), -0.75, b[1])
		add_child(n)
	for z: float in [-14.0, -33.0, -52.0]:
		var n := KenneyKit.spawn("watercraft", "buoy", Color(0.8, 0.7, 0.65), false)
		n.scale = Vector3.ONE * 0.6
		n.position = Vector3(rng.randf_range(-1.5, 1.5), -0.6, z)
		add_child(n)


func _kenney_barge() -> void:
	var root := _node(self, "Barge")
	var p := Vector3(0, -0.72, 2.0)
	var n := KenneyKit.spawn("watercraft", "boat-house-a", Color(0.6, 0.56, 0.54), false)
	n.scale = Vector3.ONE * 1.1
	n.position = p
	root.add_child(n)
	var ab := KenneyKit.bounds("watercraft", "boat-house-a")
	var top := ab.end.y * 1.1
	# lantern on the bow and string lights to the stern, for the cosy glow
	var bow := p + Vector3(0, top * 0.55, -2.3)
	var stern := p + Vector3(0, top + 0.1, 1.6)
	G.add(_sphere(0.1, 8), _at(bow), glow, Color(1.0, 0.65, 0.3, 1.6))
	var string := ProcMesh.catenary(bow + Vector3(0, 0.1, 0), stern, 0.3, 12)
	M.add(ProcMesh.tube(string, 0.006, 3), Transform3D.IDENTITY, metal, Color(0.02, 0.02, 0.02))
	for k in range(1, string.size() - 1):
		var bc: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.35, 0.3), Color(0.5, 0.9, 0.8)][k % 3]
		G.add(_sphere(0.045, 6), _at(string[k] + Vector3(0, -0.05, 0)), glow, Color(bc.r, bc.g, bc.b, 1.2))
	var lantern := _omni(root, bow, Color(1.0, 0.62, 0.3), 1.8, 5.0, 1.5)
	lantern.shadow_enabled = true
	_omni(root, p + Vector3(1.2, 3.6, 3.4), Color(1.0, 0.72, 0.5), 1.4, 5.5, 0.3).name = "Fill"
	# lived-in roof: tarp, crates, plants, a lamp, rope and a cooler
	var roof_y := p.y + top
	M.add_box(Vector3(1.5, 0.04, 2.0), Vector3(0.1, roof_y + 0.02, 0.4), paint, Color(0.12, 0.2, 0.22), 0.02, Vector3(0, 0.05, 0.02))
	for c: Array in [[Vector3(-0.55, 0, 1.1), Color(0.35, 0.22, 0.12)], [Vector3(-0.55, 0.4, 1.1), Color(0.4, 0.26, 0.14)], [Vector3(0.5, 0, -0.4), Color(0.12, 0.3, 0.45)]]:
		M.add_box(Vector3(0.45, 0.38, 0.45), Vector3(c[0].x, roof_y + 0.21 + c[0].y, c[0].z + 0.4), paint, c[1], 0.03, Vector3(0, rng.randf() * 0.5, 0))
	for pp: Vector3 in [Vector3(0.55, 0, 1.3), Vector3(0.6, 0, 0.5), Vector3(-0.6, 0, -0.5)]:
		var pot := Vector3(pp.x, roof_y + 0.14, pp.z)
		M.add(_cyl(0.15, 0.11, 0.26, 8), _at(pot), paint, Color(0.5, 0.22, 0.1))
		M.add(_sphere(0.24, 6), _at(pot + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), paint, Color(0.1, 0.28, 0.12))
	var rope := TorusMesh.new()
	rope.inner_radius = 0.12
	rope.outer_radius = 0.2
	rope.rings = 10
	rope.ring_segments = 5
	M.add(rope, _at(Vector3(-0.2, roof_y + 0.05, -0.9)), paint, Color(0.55, 0.45, 0.3))
	M.add_box(Vector3(0.55, 0.32, 0.35), Vector3(0.0, roof_y + 0.18, -0.2), paint, Color(0.75, 0.75, 0.72), 0.04)
	var lamp_p := Vector3(-0.6, roof_y, 0.2)
	M.add(_cyl(0.015, 0.02, 0.6, 5), _at(lamp_p + Vector3(0, 0.3, 0)), metal, Color(0.1, 0.1, 0.1))
	G.add(_cyl(0.07, 0.09, 0.16, 8), _at(lamp_p + Vector3(0, 0.66, 0)), glow, Color(1.0, 0.7, 0.4, 1.0))
	_omni(root, lamp_p + Vector3(0, 0.7, 0), Color(1.0, 0.68, 0.4), 0.9, 3.5, 0.8).name = "RoofLamp"


# --- density: street signs, steam, people -------------------------------------

const SIGN_WORDS := ["BAR", "OPEN", "BAIT", "EEL", "SAKE", "TEA", "CAFE", "PAWN", "FISH", "LIVE", "CASH",
		"DATA", "FIX", "INK", "HOT", "BATH", "SOBA", "DIVE", "GIN", "ROOMS", "TAROT", "VHS", "WIRE"]
const SIGN_COLS := ["pink", "pink", "cyan", "cyan", "pink", "cyan", "amber", "red"]


func _street_signs(side: float, cz: float, w: float, h: float) -> void:
	var face := PI * 0.5 if side < 0.0 else -PI * 0.5
	for k in rng.randi_range(2, 5):
		var z := cz + rng.randf_range(-w * 0.42, w * 0.42)
		var word: String = _pick(SIGN_WORDS)
		var col: String = _pick(SIGN_COLS)
		var roll := rng.randf()
		if roll < 0.45:
			# projecting vertical sign, letters stacked, on two brackets
			var y := rng.randf_range(3.4, minf(h - 1.5, 8.0))
			var x := side * rng.randf_range(8.0, 8.4)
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
			s.position = Vector3(x, y, z)
			s.rotation.y = 0.0 if rng.randf() < 0.75 else PI
			add_child(s)
			for dy: float in [-0.5, 0.5]:
				M.add_box(Vector3(absf(9.0 - absf(x)) + 0.1, 0.05, 0.05), Vector3(side * (9.0 + absf(x)) * 0.5, y + dy * word.length() * 0.35, z), metal, Color(0.1, 0.1, 0.1), 0.01)
		elif roll < 0.75:
			# flat sign on the wall over the shop
			var s := NeonSign.new()
			s.text = word
			s.color = NEON[col]
			s.show_frame = false
			s.font_size = 40
			s.glow_energy = 4.5
			s.cast_light = false
			s.flicker = NeonSign.Flicker.HUM
			s.position = Vector3(_fx(side, 0.12), rng.randf_range(2.9, 3.6), z)
			s.rotation.y = face
			add_child(s)
		else:
			# a stack of small light boxes sticking out from the wall
			var y := rng.randf_range(3.0, 5.5)
			for j in rng.randi_range(2, 4):
				var c: Color = NEON[_pick(SIGN_COLS)]
				var bh := rng.randf_range(0.35, 0.6)
				M.add_box(Vector3(0.55, bh + 0.06, 0.16), Vector3(side * 8.55, y, z), paint, Color(0.04, 0.04, 0.05), 0.03)
				for f: float in [-1.0, 1.0]:
					G.add_box(Vector3(0.46, bh - 0.06, 0.01), Vector3(side * 8.55, y, z + f * 0.085), glow, Color(c.r, c.g, c.b, 0.35), 0.005)
				y += bh + 0.12


var _steam_mat: ShaderMaterial
func _steam(pos: Vector3, size: float) -> void:
	if _steam_mat == null:
		_steam_mat = ShaderMaterial.new()
		_steam_mat.shader = load(K + "props/steam.gdshader")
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
	add_child(p)


func _crowd() -> void:
	var coats := [Color(0.08, 0.08, 0.1), Color(0.15, 0.1, 0.08), Color(0.06, 0.1, 0.12), Color(0.2, 0.05, 0.06), Color(0.12, 0.12, 0.1)]
	for k in 16:
		var side := -1.0 if k % 2 == 0 else 1.0
		var z := 12.0 - k * 3.6 + rng.randf_range(-1.0, 1.0)
		var x := side * rng.randf_range(5.4, 8.2)
		if side > 0.0 and z > -10.0 and z < -2.0:
			continue # keep the low puddle shot's foreground clear
		var pose: Pose = _pick([Pose.STAND, Pose.WALK, Pose.WALK, Pose.STAND])
		var yaw := rng.randf() * TAU if pose == Pose.STAND else (0.0 if rng.randf() < 0.5 else PI)
		_person(Vector3(x, 0.0, z), yaw, _pick(coats), rng.randf() < 0.5, pose)
	# a few leaning on the canal railings, looking at the water
	for z: float in [-3.0, -21.0, -37.0]:
		var side := 1.0 if int(absf(z)) % 2 == 0 else -1.0
		_person(Vector3(side * 4.75, 0.0, z), side * PI * 0.5, _pick(coats), false, Pose.LEAN)


enum Pose { STAND, WALK, LEAN, SIT }


## A low-poly person: legs, tapered coat, shoulders, arms, head, and optional
## hat, bag and umbrella. Poses: standing, mid-stride, leaning, sitting.
func _person(p: Vector3, yaw: float, coat: Color, umbrella: bool, pose := Pose.STAND) -> void:
	var b := Basis(Vector3.UP, yaw)
	var sc := rng.randf_range(0.9, 1.08)
	var tilt := Basis(Vector3.RIGHT, -0.18) if pose == Pose.LEAN else Basis.IDENTITY
	var at := func(off: Vector3) -> Vector3: return p + b * (tilt * (off * sc))
	var trousers := Color(0.04, 0.04, 0.05) if rng.randf() < 0.7 else Color(0.1, 0.09, 0.12)
	var skin: Color = _pick([Color(0.55, 0.38, 0.28), Color(0.4, 0.27, 0.2), Color(0.7, 0.52, 0.4), Color(0.28, 0.18, 0.13)])
	var hip_y := 0.45 if pose == Pose.SIT else 0.82
	# legs
	for side_l: float in [-1.0, 1.0]:
		var hip: Vector3 = at.call(Vector3(side_l * 0.09, hip_y, 0))
		var foot: Vector3
		match pose:
			Pose.WALK:
				foot = at.call(Vector3(side_l * 0.1, 0.04, side_l * 0.22))
			Pose.SIT:
				foot = at.call(Vector3(side_l * 0.1, 0.04, -0.45))
			_:
				foot = at.call(Vector3(side_l * 0.11, 0.04, 0))
		var knee := (hip + foot) * 0.5 + b * Vector3(0, 0.02, -0.06 if pose != Pose.SIT else -0.4)
		if pose == Pose.SIT:
			knee = at.call(Vector3(side_l * 0.1, hip_y + 0.02, -0.42))
		M.add(ProcMesh.tube(PackedVector3Array([hip, knee, foot]), 0.055 * sc, 5), Transform3D.IDENTITY, paint, trousers)
		M.add_box(Vector3(0.1, 0.07, 0.22) * sc, foot + b * Vector3(0, 0, -0.05), paint, Color(0.03, 0.03, 0.03), 0.02, Vector3(0, yaw, 0))
	# coat: tapered body with a flared hem, shoulders, collar
	var waist_y := hip_y + 0.05
	M.add(_cyl(0.19 * sc, 0.25 * sc, 0.7 * sc, 8), Transform3D(b * tilt, at.call(Vector3(0, waist_y + 0.3, 0))), paint, coat)
	M.add(_sphere(0.21 * sc, 8), Transform3D((b * tilt).scaled(Vector3(1.15, 0.55, 0.8)), at.call(Vector3(0, waist_y + 0.66, 0))), paint, coat)
	var scarf: Color = _pick([coat * 0.7, Color(0.5, 0.08, 0.1), Color(0.08, 0.3, 0.32), Color(0.45, 0.4, 0.3)])
	M.add(_cyl(0.09 * sc, 0.12 * sc, 0.1 * sc, 8), Transform3D(b * tilt, at.call(Vector3(0, waist_y + 0.78, 0))), paint, scarf)
	# head and hat / hood
	var head: Vector3 = at.call(Vector3(0, waist_y + 0.93, 0))
	M.add(_sphere(0.105 * sc, 8), _at(head), paint, skin)
	var hat_roll := rng.randf()
	if hat_roll < 0.35:
		M.add(_cyl(0.17 * sc, 0.17 * sc, 0.015, 12), _at(head + Vector3(0, 0.07 * sc, 0)), paint, Color(0.05, 0.05, 0.06))
		M.add(_cyl(0.085 * sc, 0.1 * sc, 0.12 * sc, 10), _at(head + Vector3(0, 0.13 * sc, 0)), paint, Color(0.05, 0.05, 0.06))
	elif hat_roll < 0.6:
		M.add(_sphere(0.13 * sc, 8), Transform3D(b.scaled(Vector3(1, 1.05, 1.1)), head + b * Vector3(0, 0.02, 0.03)), paint, coat * 0.85)
	# arms: one may hold the umbrella up, the other hangs or carries a bag
	var shoulder_y := waist_y + 0.62
	for side_a: float in [-1.0, 1.0]:
		var sh: Vector3 = at.call(Vector3(side_a * 0.24, shoulder_y, 0))
		var hand: Vector3
		if umbrella and side_a > 0.0:
			hand = at.call(Vector3(0.12, shoulder_y + 0.05, -0.2))
		elif pose == Pose.LEAN:
			hand = at.call(Vector3(side_a * 0.25, shoulder_y - 0.25, -0.4))
		elif pose == Pose.WALK:
			hand = at.call(Vector3(side_a * 0.27, shoulder_y - 0.55, -side_a * 0.15))
		else:
			hand = at.call(Vector3(side_a * 0.27, shoulder_y - 0.58, 0.02))
		var elbow := (sh + hand) * 0.5 + b * Vector3(side_a * 0.05, -0.05, 0.05)
		M.add(ProcMesh.tube(PackedVector3Array([sh, elbow, hand]), 0.048 * sc, 5), Transform3D.IDENTITY, paint, coat * 0.9)
		M.add(_sphere(0.04 * sc, 6), _at(hand), paint, skin)
		if side_a < 0.0 and not umbrella and rng.randf() < 0.45 and pose != Pose.SIT:
			var bag: Color = _pick([Color(0.3, 0.18, 0.1), Color(0.08, 0.08, 0.08), Color(0.5, 0.45, 0.4)])
			M.add_box(Vector3(0.08, 0.26, 0.3) * sc, hand + Vector3(0, -0.16, 0), paint, bag, 0.02, Vector3(0, yaw, 0))
	if umbrella:
		var grip: Vector3 = at.call(Vector3(0.12, shoulder_y + 0.05, -0.2))
		var top := grip + Vector3(0, 0.75, 0)
		var canopy: Color = _pick([Color(0.05, 0.05, 0.07), Color(0.05, 0.05, 0.07), Color(0.3, 0.04, 0.08), Color(0.6, 0.6, 0.65)])
		M.add(_cyl(0.02, 0.62, 0.24, 12), _at(top), paint, canopy)
		var shaft := PackedVector3Array([grip, top])
		if rng.randf() < 0.4:
			var gc: Color = NEON["cyan"] if rng.randf() < 0.5 else NEON["pink"]
			G.add(ProcMesh.tube(shaft, 0.016, 4), Transform3D.IDENTITY, glow, Color(gc.r, gc.g, gc.b, 1.4))
			G.add(_cyl(0.6, 0.6, 0.015, 16), _at(top + Vector3(0, -0.12, 0)), glow, Color(gc.r, gc.g, gc.b, 0.35))
		else:
			M.add(ProcMesh.tube(shaft, 0.012, 4), Transform3D.IDENTITY, metal, Color(0.1, 0.1, 0.1))


## Things on the water: floating rubbish caught along the walls, glow sticks,
## floating candle lanterns, and a small boat passing with its own light.
func _canal_life(lights: Node3D) -> void:
	var wy := -0.59
	for k in 46:
		var near_wall := rng.randf() < 0.65
		var x := (rng.randf_range(2.6, 3.8) * (1.0 if rng.randf() < 0.5 else -1.0)) if near_wall else rng.randf_range(-2.5, 2.5)
		var z := rng.randf_range(-60.0, 6.0)
		var rot := Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
		var roll := rng.randf()
		if roll < 0.35:
			M.add_box(Vector3(rng.randf_range(0.6, 1.4), 0.06, 0.14), Vector3(x, wy, z), paint, Color(0.25, 0.17, 0.1), 0.01, rot)
		elif roll < 0.6:
			M.add(_cyl(0.035, 0.035, 0.12, 6), _at(Vector3(x, wy, z), Vector3(PI * 0.5, rot.y, 0)), metal, _pick([Color(0.6, 0.1, 0.1), Color(0.7, 0.7, 0.72), Color(0.1, 0.4, 0.2)]))
		elif roll < 0.8:
			M.add_box(Vector3(0.3, 0.12, 0.25), Vector3(x, wy, z), paint, Color(0.55, 0.5, 0.42), 0.02, rot)
		else:
			M.add(_sphere(0.09, 6), _at(Vector3(x, wy, z), rot, Vector3(1, 0.6, 1)), paint, Color(0.08, 0.08, 0.09))
	for k in 9:
		var gc: Color = NEON["cyan"] if k % 2 == 0 else NEON["pink"]
		G.add(_cyl(0.018, 0.018, 0.18, 5), _at(Vector3(rng.randf_range(-3.5, 3.5), wy + 0.01, rng.randf_range(-50.0, 4.0)), Vector3(PI * 0.5, rng.randf() * TAU, 0)), glow, Color(gc.r, gc.g, gc.b, 1.6))
	# floating candle lanterns drifting down the canal
	for k in 7:
		var lp := Vector3(rng.randf_range(-2.0, 2.0), wy + 0.02, -6.0 - k * 3.2 + rng.randf_range(-1.0, 1.0))
		M.add_box(Vector3(0.24, 0.04, 0.24), lp, paint, Color(0.3, 0.2, 0.12), 0.01)
		G.add_box(Vector3(0.2, 0.22, 0.2), lp + Vector3(0, 0.13, 0), glow, Color(1.0, 0.62, 0.3, 0.7), 0.01)
	_omni(lights, Vector3(0.0, -0.2, -12.0), Color(1.0, 0.6, 0.3), 0.8, 6.0, 0.8).name = "CandleGlow"
	# a small boat passing the other way, with a lamp and two people
	var bp := Vector3(1.4, -0.75, -17.0)
	var boat := KenneyKit.spawn("watercraft", "boat-row-large", Color(0.55, 0.5, 0.45), false)
	boat.position = bp
	boat.rotation.y = PI + 0.12
	add_child(boat)
	_person(bp + Vector3(0.0, 0.35, 0.6), 0.0, Color(0.08, 0.1, 0.12), false, Pose.SIT)
	_person(bp + Vector3(0.0, 0.35, -0.5), PI, Color(0.2, 0.06, 0.06), true, Pose.SIT)
	var pole := bp + Vector3(-0.8, 0.4, -1.1)
	M.add(_cyl(0.02, 0.025, 1.4, 5), _at(pole + Vector3(0, 0.7, 0)), metal, Color(0.1, 0.1, 0.1))
	G.add(_sphere(0.08, 8), _at(pole + Vector3(0, 1.45, 0)), glow, Color(0.6, 0.95, 1.0, 1.4))
	_omni(lights, pole + Vector3(0, 1.4, 0), Color(0.55, 0.9, 1.0), 1.5, 6.0, 1.5).name = "BoatLamp"
