class_name HarbourProps
extends RefCounted
# What the harbour cast hold and wear beyond their models, in the same flat facets. Colours are display values.

const CLOTH := preload("res://assets/harbour_cast/harbour_fabric.gdshader")
const STEEL := Color("a39c8e")
const STEEL_IN := Color("4d4841")
const WALNUT := Color("7a4e2d")
const CREAM := Color("d9c9a3")
const OXBLOOD := Color("5e1f22")
const MUSTARD := Color("d59a1f")
const TEAL := Color("1f8f88")
const HEX_GREEN := Color("4dff80")
const AMBER := Color("ffb347")
const TEAL_LIGHT := Color("5fe3d6")
const RUST := Color("96492a")
const LEATHER := Color("6b3f22")
const GREY_HAIR := Color("a8a29a")
const STAIN := Color("a98d62")

const BOWL := 0.078
const BOWL_DEEP := 0.06
const HANDLE := 0.36

static func material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = CLOTH
	made.set_shader_parameter(&"carried", true)
	return made

static func lamp(colour: Color) -> ShaderMaterial:
	var made := material()
	made.set_shader_parameter(&"glow", colour)
	return made

# A box of six quads, narrowed toward its top by `taper`
static func _box(st: SurfaceTool, at: Transform3D, size: Vector3, colour: Color, taper := 1.0) -> void:
	var h := size / 2.0
	var p: Array[Vector3] = []
	for y: float in [-h.y, h.y]:
		var t := taper if y > 0.0 else 1.0
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			p.append(at * Vector3(corner.x * h.x * t, y, corner.y * h.z * t))
	for i: int in 4:
		var j := (i + 1) % 4
		_quad(st, p[i + 4], p[j + 4], p[j], p[i], colour)
	_quad(st, p[7], p[6], p[5], p[4], colour.lightened(0.08))
	_quad(st, p[0], p[1], p[2], p[3], colour.darkened(0.2))

static func _started() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

# A welder's visor on a strap, pushed up off the eyes: the strap and frame, and the lens apart since it glows
static func visor() -> Dictionary:
	const AROUND := 12
	var strap := _started()
	var lens := _started()
	var at := func(a: float, y: float, out: float) -> Vector3:
		return Vector3(sin(a) * (0.106 + out), 1.7 + y + 0.022 * cos(a), -0.012 + cos(a) * (0.128 + out))
	for i: int in AROUND:
		var a := TAU * i / AROUND
		var b := TAU * (i + 1) / AROUND
		_quad(strap, at.call(a, 0.014, 0.004), at.call(b, 0.014, 0.004), at.call(b, -0.014, 0.004), at.call(a, -0.014, 0.004), STEEL_IN)
	const PANES := 6
	for i: int in PANES:
		var a := lerpf(-1.15, 1.15, float(i) / PANES)
		var b := lerpf(-1.15, 1.15, float(i + 1) / PANES)
		_quad(lens, at.call(a, 0.02, 0.018), at.call(b, 0.02, 0.018), at.call(b, -0.014, 0.026), at.call(a, -0.014, 0.026), Color.WHITE)
		for edge: Vector2 in [Vector2(0.02, 0.036), Vector2(-0.03, -0.014)]:
			_quad(strap, at.call(a, edge.y, 0.024), at.call(b, edge.y, 0.024), at.call(b, edge.x, 0.03), at.call(a, edge.x, 0.03), STEEL)
			_quad(strap, at.call(a, edge.y, 0.024), at.call(b, edge.y, 0.024), at.call(b, edge.y, -0.004), at.call(a, edge.y, -0.004), STEEL_IN)
	return {"band": _finish(strap, "VisorBand"), "lens": _finish(lens, "VisorLens")}

# From the left shoulder, down across the front to the right hip, and back up behind
static func satchel_strap() -> ArrayMesh:
	const STEPS := 9
	var st := _started()
	for face: float in [1.0, -1.0]:
		for i: int in STEPS:
			var a := _on_strap(float(i) / STEPS, face)
			var b := _on_strap(float(i + 1) / STEPS, face)
			var wide := Vector3(0.018, 0.012, 0)
			_quad(st, a - wide, a + wide, b + wide, b - wide, LEATHER.darkened(0.12 * (i % 2)))
	return _finish(st, "Strap")

static func _on_strap(t: float, face: float) -> Vector3:
	var x := lerpf(0.085, -0.215, t)
	var round_body := sqrt(maxf(0.0, 1.0 - pow(x / 0.235, 2.0)))
	var over := smoothstep(0.0, 0.22, t)
	return Vector3(x, lerpf(1.512, 0.95, t), -0.012 + face * lerpf(0.0, 0.135 * round_body, over))

static func satchel() -> ArrayMesh:
	var st := _started()
	_box(st, Transform3D.IDENTITY, Vector3(0.27, 0.2, 0.085), LEATHER)
	_box(st, Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.035, 0.05)), Vector3(0.28, 0.145, 0.016), LEATHER.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		_box(st, Transform3D(Basis.IDENTITY, Vector3(side * 0.075, -0.035, 0.06)), Vector3(0.022, 0.05, 0.012), STEEL)
	_box(st, Transform3D(Basis.IDENTITY, Vector3(-0.03, 0.115, 0.0)), Vector3(0.16, 0.05, 0.05), CREAM)  # Post
	return _finish(st, "Satchel")

# A flat cap, its open side down (-y) and its peak forward (+z)
static func cap() -> ArrayMesh:
	const AROUND := 9
	var st := _started()
	var rings: Array[Vector2] = [Vector2(0.078, 0.0), Vector2(0.09, 0.035), Vector2(0.07, 0.066), Vector2(0.0, 0.078)]
	for i: int in AROUND:
		var p := Vector3(cos(TAU * i / AROUND), 0, sin(TAU * i / AROUND))
		var q := Vector3(cos(TAU * (i + 1) / AROUND), 0, sin(TAU * (i + 1) / AROUND))
		for k: int in rings.size() - 1:
			_quad(st, p * rings[k + 1].x + Vector3.UP * rings[k + 1].y, q * rings[k + 1].x + Vector3.UP * rings[k + 1].y,
				q * rings[k].x + Vector3.UP * rings[k].y, p * rings[k].x + Vector3.UP * rings[k].y, RUST.darkened(0.14 * (i % 2)))
	for i: int in 4:
		var a := lerpf(0.5, PI - 0.5, i / 4.0)
		var b := lerpf(0.5, PI - 0.5, (i + 1) / 4.0)
		_quad(st, Vector3(cos(a) * 0.08, 0.006, sin(a) * 0.08), Vector3(cos(b) * 0.08, 0.006, sin(b) * 0.08),
			Vector3(cos(b) * 0.1, -0.014, sin(b) * 0.165), Vector3(cos(a) * 0.1, -0.014, sin(a) * 0.165), RUST.darkened(0.35))
	return _finish(st, "Cap")

# A transistor radio on a cord round the neck: the set, and its dial apart since it glows
static func radio() -> Dictionary:
	var st := _started()
	var at := Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 1.13, 0.215))
	_box(st, at, Vector3(0.17, 0.105, 0.045), CREAM)
	_box(st, at * Transform3D(Basis.IDENTITY, Vector3(-0.035, 0, 0.024)), Vector3(0.085, 0.082, 0.006), WALNUT)
	for i: int in 4:
		_box(st, at * Transform3D(Basis.IDENTITY, Vector3(-0.035, -0.027 + 0.018 * i, 0.028)), Vector3(0.07, 0.006, 0.004), CREAM.darkened(0.25))
	_box(st, at * Transform3D(Basis.IDENTITY, Vector3(0.048, -0.026, 0.028)), Vector3(0.032, 0.032, 0.012), RUST)
	_tube(st, at * Vector3(0.075, 0.05, 0), at * Vector3(0.13, 0.27, -0.01), 0.004, 0.002, 4, STEEL)
	for side: float in [-1.0, 1.0]:
		_tube(st, at * Vector3(side * 0.08, 0.05, 0), Vector3(side * 0.075, 1.47, 0.085), 0.005, 0.005, 4, LEATHER)
	var dial := _started()
	_box(dial, at * Transform3D(Basis.IDENTITY, Vector3(0.048, 0.022, 0.024)), Vector3(0.05, 0.026, 0.006), Color.WHITE)
	return {"case": _finish(st, "Radio"), "dial": _finish(dial, "RadioDial")}

# Big square seventies sunglasses, in the angler's measure
static func shades() -> ArrayMesh:
	var st := _started()
	const TINT := Color("3a2116")
	const FRAME := Color("c9962e")
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * 0.034, 1.606, 0.098)
		var turn := Basis(Vector3.UP, side * 0.32)
		var rim: Array[Vector2] = [Vector2(-0.029, 0.02), Vector2(0.029, 0.022), Vector2(0.034, -0.002), Vector2(0.022, -0.026), Vector2(-0.018, -0.026), Vector2(-0.03, -0.006)]
		for i: int in rim.size():
			var a := Vector3(rim[i].x * side, rim[i].y, 0)
			var b := Vector3(rim[(i + 1) % rim.size()].x * side, rim[(i + 1) % rim.size()].y, 0)
			_quad(st, middle + turn * (a * 1.17), middle + turn * (b * 1.17), middle + turn * b, middle + turn * a, FRAME)
			_quad(st, middle + turn * (a + Vector3(0, 0, 0.002)), middle + turn * (b + Vector3(0, 0, 0.002)), middle + Vector3(0, 0, 0.004), middle + Vector3(0, 0, 0.004), TINT.lightened(0.07 * (i % 2)))
		_tube(st, middle + turn * Vector3(side * 0.036, 0.008, 0), Vector3(side * 0.088, 1.612, 0.0), 0.004, 0.004, 4, FRAME)
	_tube(st, Vector3(-0.01, 1.61, 0.106), Vector3(0.01, 1.61, 0.106), 0.004, 0.004, 4, FRAME)
	return _finish(st, "Shades")

# Binoculars looking down +z, the lenses apart since they glow
static func binoculars() -> Dictionary:
	var st := _started()
	var lenses := _started()
	for side: float in [-1.0, 1.0]:
		var x := side * 0.034
		_tube(st, Vector3(x * 0.85, 0, -0.06), Vector3(x * 0.85, 0, -0.02), 0.018, 0.02, 7, STEEL_IN)
		_tube(st, Vector3(x * 0.85, 0, -0.02), Vector3(x, 0, 0.02), 0.02, 0.031, 7, Color("2b2420"))
		_tube(st, Vector3(x, 0, 0.02), Vector3(x, 0, 0.075), 0.031, 0.033, 7, Color("2b2420"))
		_tube(st, Vector3(x, 0, 0.066), Vector3(x, 0, 0.076), 0.035, 0.035, 7, Color("b18b49"))
		_tube(lenses, Vector3(x, 0, 0.07), Vector3(x, 0, 0.066), 0.03, 0.0, 7, Color.WHITE)
	_box(st, Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0)), Vector3(0.05, 0.02, 0.05), STEEL_IN)
	return {"body": _finish(st, "Binoculars"), "lenses": _finish(lenses, "BinocularLenses")}

# A tin of koi feed, its lid off
static func feed_tin() -> ArrayMesh:
	var st := _started()
	const R := 0.043
	_tube(st, Vector3(0, -0.055, 0), Vector3(0, -0.03, 0), R, R, 10, MUSTARD)
	_tube(st, Vector3(0, -0.03, 0), Vector3(0, 0.03, 0), R, R, 10, TEAL)
	_tube(st, Vector3(0, 0.03, 0), Vector3(0, 0.055, 0), R, R, 10, MUSTARD)
	_tube(st, Vector3(0, 0.055, 0), Vector3(0, 0.058, 0), R + 0.003, R + 0.003, 10, STEEL)
	_tube(st, Vector3(0, 0.044, 0), Vector3(0, 0.046, 0), R, 0.0, 10, RUST.darkened(0.3))
	_tube(st, Vector3(0, -0.055, 0), Vector3(0, -0.0551, 0), R, 0.0, 10, STEEL)
	return _finish(st, "FeedTin")

# A bowl of noodles, its side at the origin where the left hand has it
static func noodle_bowl() -> ArrayMesh:
	var st := _started()
	var middle := Vector3(-0.045, 0, 0.045)
	_tube(st, middle + Vector3(0, -0.045, 0), middle + Vector3(0, -0.03, 0), 0.035, 0.035, 10, OXBLOOD)
	_tube(st, middle + Vector3(0, -0.03, 0), middle + Vector3(0, 0.02, 0), 0.04, 0.076, 10, CREAM)
	_tube(st, middle + Vector3(0, 0.02, 0), middle + Vector3(0, 0.035, 0), 0.076, 0.08, 10, OXBLOOD)
	_tube(st, middle + Vector3(0, 0.026, 0), middle + Vector3(0, 0.034, 0), 0.075, 0.0, 10, MUSTARD.lightened(0.25))
	return _finish(st, "Bowl")

static func chopsticks() -> ArrayMesh:
	var st := _started()
	for side: float in [-1.0, 1.0]:
		_tube(st, Vector3(side * 0.006, -0.07, 0), Vector3(side * 0.002, 0.15, 0), 0.004, 0.003, 4, WALNUT.lightened(0.25))
	return _finish(st, "Chopsticks")

# A docker's felt hat with a broad brim, in the angler's measure
static func brimmed_hat() -> ArrayMesh:
	const AROUND := 12
	const FELT := Color("54402c")
	var st := _started()
	var rings: Array[Vector3] = [Vector3(0.0, 1.81, 0), Vector3(0.055, 1.832, 0), Vector3(0.09, 1.815, 0), Vector3(0.103, 1.735, 0), Vector3(0.108, 1.7, 0), Vector3(0.19, 1.69, 0), Vector3(0.198, 1.682, 0), Vector3(0.106, 1.69, 0)]
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * i / AROUND
		var brim := 0.028 * cos(2.0 * a) if k in [5, 6] else 0.0
		return Vector3(cos(a) * rings[k].x * 0.95, rings[k].y + brim, -0.008 + sin(a) * rings[k].x * 1.16)
	for i: int in AROUND:
		for k: int in rings.size() - 1:
			_quad(st, at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1), RUST if k == 3 else FELT.darkened(0.1 * (i % 2)))
	return _finish(st, "Hat")

# A soup ladle: the handle runs down -y from the wrist, and the bowl on its foot opens
# backwards (-z): towards you with the arm raised, upwards with it held out
# The harbour's enamel pin, a low sun over a wave: the one thing everybody in the ward wears
static func pin() -> ArrayMesh:
	const ACROSS := 0.032
	var st := _started()
	for layer: Array in [[1.0, 0.004, CREAM], [0.82, 0.006, TEAL]]:
		var rim: Array[Vector3] = []
		for i: int in 8:
			rim.append(Vector3(cos(i * TAU / 8.0 + PI / 8.0), sin(i * TAU / 8.0 + PI / 8.0), 0) * ACROSS * float(layer[0]) + Vector3(0, 0, layer[1]))
		for four: Array in [[0, 1, 2, 3], [0, 3, 4, 7], [4, 5, 6, 7]]:
			_quad(st, rim[four[3]], rim[four[2]], rim[four[1]], rim[four[0]], layer[2])
	var face := func(x: float, y: float) -> Vector3: return Vector3(x * ACROSS, y * ACROSS, 0.008)
	_quad(st, face.call(-0.25, 0.42), face.call(0.25, 0.42), face.call(0.45, 0.0), face.call(-0.45, 0.0), AMBER)
	for i: int in 4:
		var x := -0.6 + i * 0.3
		var up := 0.12 * (i % 2)
		_quad(st, face.call(x, -0.18 + up), face.call(x + 0.3, -0.06 - up), face.call(x + 0.3, -0.24 - up), face.call(x, -0.36 + up), CREAM)
	return _finish(st, "Pin")

static func ladle() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, Vector3(0, 0.03, 0), Vector3(0, -0.05, 0), 0.026, 0.022, 7, STEEL_IN)
	_tube(st, Vector3(0, -0.05, 0), Vector3(0, -0.13, 0), 0.016, 0.014, 6, WALNUT)
	_tube(st, Vector3(0, -0.13, 0), Vector3(0, -HANDLE, 0), 0.008, 0.008, 5, STEEL)
	var rim := Vector3(0, -HANDLE, 0)
	var tip := Basis(Vector3.UP, PI - 0.5) * Basis(Vector3.RIGHT, 1.75)
	var middle := rim + tip * Vector3(0, 0, BOWL)
	const AROUND := 12
	const DOWN := 4
	for i: int in AROUND:
		for k: int in DOWN:
			var a := middle + tip * _on_bowl(i, k, AROUND, DOWN, 1.0)
			var b := middle + tip * _on_bowl(i + 1, k, AROUND, DOWN, 1.0)
			var c := middle + tip * _on_bowl(i + 1, k + 1, AROUND, DOWN, 1.0)
			var d := middle + tip * _on_bowl(i, k + 1, AROUND, DOWN, 1.0)
			_quad(st, a, b, c, d, STEEL)
			var inner := tip * Vector3(0, 0.004, 0)
			_quad(st, middle + inner + tip * _on_bowl(i, k, AROUND, DOWN, 0.9), middle + inner + tip * _on_bowl(i, k + 1, AROUND, DOWN, 0.9),
				middle + inner + tip * _on_bowl(i + 1, k + 1, AROUND, DOWN, 0.9), middle + inner + tip * _on_bowl(i + 1, k, AROUND, DOWN, 0.9), STEEL_IN)
		_quad(st, middle + tip * _on_bowl(i, 0, AROUND, DOWN, 1.05), middle + tip * _on_bowl(i, 0, AROUND, DOWN, 0.88),
			middle + tip * _on_bowl(i + 1, 0, AROUND, DOWN, 0.88), middle + tip * _on_bowl(i + 1, 0, AROUND, DOWN, 1.05), STEEL.lightened(0.25))
	return _finish(st, "Ladle")

static func _on_bowl(i: int, k: int, around: int, down: int, size: float) -> Vector3:
	var a := TAU * i / around
	var e := PI / 2.0 * k / down
	return Vector3(cos(a) * cos(e) * BOWL, -sin(e) * BOWL_DEEP, sin(a) * cos(e) * BOWL) * size

# Half of an apron, wrapped round the front: columns fan out, with a fold in every other one
static func apron(part: String, top: float, bottom: float, width_top: float, width_bottom: float, out: float) -> ArrayMesh:
	const COLUMNS := 8
	const ROWS := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, k: int) -> Vector3:
		var u := float(i) / COLUMNS * 2.0 - 1.0
		var v := float(k) / ROWS
		var width: float = lerpf(width_top, width_bottom, v) / 2.0
		var fold := (0.012 if i % 2 else -0.004) * v
		var sag := 0.012 * sin(i * 2.3) if k == ROWS else 0.0
		return Vector3(u * width, lerpf(top, bottom, v) + sag, out + 0.035 * v - 0.075 * u * u + fold)
	for i: int in COLUMNS:
		for k: int in ROWS:
			var colour := CREAM
			if k == ROWS - 1:
				colour = OXBLOOD if part == "Skirt" else CREAM
			elif part == "Bib" and k == 0:
				colour = OXBLOOD
			elif part == "Skirt" and k == ROWS - 2:
				colour = CREAM.lerp(STAIN, 0.35 if i % 3 else 0.2)
			elif (i * 5 + k * 3) % 13 == 0:
				colour = CREAM.lerp(STAIN, 0.18)
			_quad(st, at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1), colour)
	if part == "Skirt":
		var pocket: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-0.085, 0.0), Vector2(0.085, 0.0), Vector2(0.075, -0.12), Vector2(-0.075, -0.12)]:
			pocket.append(Vector3(corner.x, lerpf(top, bottom, 0.28) + corner.y, out + 0.04))
		_quad(st, pocket[0], pocket[1], pocket[2], pocket[3], CREAM.darkened(0.06))
	else:
		for side: float in [-1.0, 1.0]:
			_quad(st, at.call(0, 0) * Vector3(-side, 1, 1), at.call(1, 0) * Vector3(-side, 1, 1), Vector3(side * 0.085, top + 0.13, out - 0.05), Vector3(side * 0.11, top + 0.13, out - 0.06), CREAM.darkened(0.1))
	return _finish(st, "Apron" + part)

# A knitted scarf wound twice round the neck, one end down the front. `neck` is the height it sits at.
static func scarf(colour: Color, neck: float) -> ArrayMesh:
	const AROUND := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector3] = [Vector3(0.062, 0.05, 0), Vector3(0.088, 0.035, 0), Vector3(0.094, 0.008, 0), Vector3(0.1, -0.02, 0), Vector3(0.085, -0.045, 0)]
	var at := func(i: int, k: int) -> Vector3:
		var a := TAU * i / AROUND
		var r := rings[k].x * (1.0 + (0.05 if i % 2 else 0.0))
		return Vector3(cos(a) * r, neck + rings[k].y - 0.014 * sin(a), sin(a) * r * 0.92)
	for i: int in AROUND:
		for k: int in rings.size() - 1:
			_quad(st, at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1), colour.darkened(0.12 if k == 2 else 0.0))
	const DROPS := 4
	for k: int in DROPS:
		var from := float(k) / DROPS
		var to := float(k + 1) / DROPS
		_quad(st, _on_tail(neck, from, -1.0), _on_tail(neck, from, 1.0), _on_tail(neck, to, 1.0), _on_tail(neck, to, -1.0), colour.darkened(0.25 if k == DROPS - 1 else 0.06 * (k % 2)))
	return _finish(st, "Scarf")

static func _on_tail(neck: float, down: float, side: float) -> Vector3:
	return Vector3(0.045 + 0.01 * down + side * lerpf(0.026, 0.036, down), neck - 0.02 - 0.2 * down, 0.1 + 0.035 * sin(down * PI * 0.8))

static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r1: float, r2: float, sides: int, colour: Color) -> void:
	for i: int in sides:
		var p := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
		var q := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
		_quad(st, a + p * r1, a + q * r1, b + q * r2, b + p * r2, colour)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	st.set_color(colour.srgb_to_linear())
	for p: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(p)

static func _finish(st: SurfaceTool, piece: String) -> ArrayMesh:
	st.generate_normals()
	var mesh := st.commit()
	mesh.resource_name = piece
	return mesh
