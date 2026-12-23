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
const STAIN := Color("a98d62")

const BOWL := 0.078
const BOWL_DEEP := 0.06
const HANDLE := 0.36

static func material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = CLOTH
	return made

# A soup ladle: the handle runs down -y from the wrist, and the bowl on its foot opens
# backwards (-z): towards you with the arm raised, upwards with it held out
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
