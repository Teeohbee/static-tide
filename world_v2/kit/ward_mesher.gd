class_name WardMesher
extends RefCounted
# Pours the ward's plain shapes (boxes, tubes, balls, cables, cloth) into named parts, each of which bakes to a mesh.
# Every shape gets an id, a thin flag and a random number, which the shaders read for ink, lamps and sway.

const Role := WardPalette.Role

const TILT := 0.025
const JITTER := 0.04
const THICKEN := 1.28
const CABLE_SCALE := 0.95
const THIN_BOX := 0.2
const THIN_TUBE := 0.11
const TURN := 6.2832

class Part:
	var name := ""
	var frame := Transform3D.IDENTITY
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var extra := PackedFloat32Array()  # role, signed id, random, sway
	var uvs := PackedVector2Array()
	var sizes := PackedVector2Array()
	var indices := PackedInt32Array()
	var glows := PackedFloat32Array()  # x, y, z, r, g, b, power, comes on at

var parts := {}
var rng: WardRng
var on_the_boat := false  # Nothing on the boat counts as thin
var next_id := 1
var _drawn_id := 1  # The shape being drawn: next_id, or the one before when joined to it
var shared_random := -1.0  # From 0: every shape takes this in place of its own
var log_vertices := false  # Keeps every vertex in the order it was made, for checking against the reference
var logged := PackedFloat32Array()

var _frames: Array[Transform3D] = [Transform3D.IDENTITY]
var _part: Part
var _part_names: Array[String] = []
var _colour := Color.WHITE
var _role := 0
var _random := 0.0
var _sway := 0.0
var _thin := false
var _is_extra := false
var _is_muted := false
var _extra_id := FIRST_EXTRA_ID
var _extra_rng := WardRng.new(9001)

const LAST_ID := 1900
const FIRST_EXTRA_ID := 1901
const EXTRA_IDS := 140

func _init(seed_value := 77) -> void:
	rng = WardRng.new(seed_value)
	begin_part("loose")

# --- Parts and frames ---

# What follows goes into this part, stored relative to the frame in force, until end_part
func begin_part(part_name: String) -> void:
	if not parts.has(part_name):
		var part := Part.new()
		part.name = part_name
		part.frame = frame()
		parts[part_name] = part
	_part_names.append(part_name)
	_part = parts[part_name]

func end_part() -> void:
	_part_names.pop_back()
	_part = parts[_part_names[-1]]

func frame() -> Transform3D:
	return _frames[-1]

func push(x := 0.0, y := 0.0, z := 0.0, turn_y := 0.0, turn_x := 0.0, turn_z := 0.0) -> void:
	var turned := Basis.from_euler(Vector3(turn_x, turn_y, turn_z), EULER_ORDER_YXZ)
	_frames.append(frame() * Transform3D(turned, Vector3(x, y, z)))

func pop() -> void:
	_frames.pop_back()

func last_random() -> float:
	return _random

# Leaves out shapes the reference has and the game doesn't, keeping the sequence in step
func skip(shapes: int, randoms: int) -> void:
	for i in shapes:
		next_id = next_id % LAST_ID + 1
	for i in randoms:
		rng.next()

# Adds shapes the reference hasn't got, without moving on the sequence everything after them is made from
func add_on(build: Callable) -> void:
	var usual := rng
	var was_extra := _is_extra
	var id := next_id
	var drawn := _drawn_id
	rng = _extra_rng
	_is_extra = true
	build.call()
	_is_extra = was_extra
	rng = usual
	next_id = id
	_drawn_id = drawn

# Runs through shapes without drawing them, keeping the sequence in step
func mute(build: Callable) -> void:
	_is_muted = true
	build.call()
	_is_muted = false

# --- Vertices ---

# options.joined draws no ink between this shape and the last, for pieces that make one thing
func start(paint: String, role: int, options := {}) -> void:
	_colour = WardPalette.colour(paint)
	_role = role
	if _is_extra:
		_extra_id = FIRST_EXTRA_ID + (_extra_id - FIRST_EXTRA_ID + 1) % EXTRA_IDS
		next_id = _extra_id
	else:
		next_id = next_id % LAST_ID + 1
	var random := rng.next()
	if not options.get("joined", false):
		_drawn_id = next_id
		_random = options.get("random", random if shared_random < 0.0 else shared_random)
	_sway = options.get("sway", 0.0)
	_thin = not on_the_boat and role == Role.CABLE

func vertex(p: Vector3, n: Vector3, u: float, v: float, du := 1.0, dv := 1.0, sway := _sway) -> int:
	if _is_muted:
		return 0
	var world := frame() * p
	var facing := (frame().basis * n).normalized()
	var signed_id := -_drawn_id if _thin else _drawn_id
	if log_vertices:
		logged.append_array([world.x, world.y, world.z, facing.x, facing.y, facing.z, _colour.r, _colour.g, _colour.b, _role,
			signed_id, _random, sway, u, v, du, dv])
	_part.points.append(_part.frame.affine_inverse() * world)
	_part.normals.append(_part.frame.basis.inverse() * facing)
	_part.colours.append(_colour)
	_part.extra.append_array([_role, signed_id, _random, sway])
	_part.uvs.append(Vector2(u, v))
	_part.sizes.append(Vector2(du, dv))
	return _part.points.size() - 1

func quad(a: int, b: int, c: int, d: int) -> void:
	if _is_muted:
		return
	_part.indices.append_array([a, b, c, a, c, d])

func triangle(a: int, b: int, c: int) -> void:
	if _is_muted:
		return
	_part.indices.append_array([a, b, c])

# --- Shapes ---

const FACES := [[0, 1, 2, 1], [0, 1, 2, -1], [2, 1, 0, 1], [2, 1, 0, -1], [0, 2, 1, 1], [0, 2, 1, -1]]

# A box about its centre. options: turn_x, turn_y, turn_z, exact (no wobble), random, sway
func box(at: Vector3, size: Vector3, paint: String, role := Role.WALL, options := {}) -> void:
	var exact: bool = options.get("exact", false)
	if not exact:
		size = size.max(Vector3.ONE * 0.07 * THICKEN)
	var tilt := 0.0 if exact else (rng.next() - 0.5) * TILT
	push(at.x, at.y, at.z, options.get("turn_y", 0.0), options.get("turn_x", 0.0), float(options.get("turn_z", 0.0)) + tilt)
	start(paint, role, options)
	var by_size := [size.x, size.y, size.z]
	by_size.sort()
	if not on_the_boat and role not in [Role.PERSON, Role.LIT, Role.CLOTH] and by_size[1] < THIN_BOX:
		_thin = true
	var half := size / 2.0
	var wobble := 0.0 if exact else JITTER * minf(1.0, float(by_size[0]) * 3.0)
	var corners: Array[Vector3] = []
	for i in 8:
		corners.append(Vector3(rng.next() - 0.5, rng.next() - 0.5, rng.next() - 0.5) * wobble if wobble > 0.0 else Vector3.ZERO)
	for face: Array in FACES:
		var i: int = face[0]
		var j: int = face[1]
		var k: int = face[2]
		var out: int = face[3]
		var flip := -1.0 if (i == 2 and out > 0) or (i == 0 and j == 1 and out < 0) or (j == 2 and out < 0) else 1.0
		var first := -1
		for v: float in [-half[j], half[j]]:
			for u: float in [-half[i], half[i]]:
				var p := Vector3.ZERO
				p[i] = u * flip
				p[j] = v
				p[k] = out * half[k]
				var n := Vector3.ZERO
				n[k] = out
				p += corners[int(p.x > 0) + 2 * int(p.y > 0) + 4 * int(p.z > 0)]
				var index := vertex(p, n, u + half[i], v + half[j], 2.0 * half[i], 2.0 * half[j])
				first = index if first < 0 else first
		quad(first, first + 1, first + 3, first + 2)
	if role == Role.LIT:
		glow(Vector3(0, 0, size.z / 2.0 + 0.7), "namber", 0.55 * minf(1.6, size.x * size.y), _random)
	pop()

# Light thrown into the ward's light volume. Nothing under water or over by the city throws any.
func glow(at: Vector3, paint: String, power: float, comes_on: float) -> void:
	var world := frame() * at
	if _is_muted or world.y <= 0.1 or world.z <= -60.0:
		return
	var c := WardPalette.colour(paint)
	var local := _part.frame.affine_inverse() * world
	_part.glows.append_array([local.x, local.y, local.z, c.r, c.g, c.b, power, comes_on])

# A tube from a to b. options: sides, exact (true radius), keep (the shape goes on), open (no caps), random, sway
func tube(a: Vector3, b: Vector3, r1: float, r2: float, paint: String, role := Role.METAL, options := {}) -> void:
	var along := b - a
	var length := along.length()
	length = length if length > 0.0 else 0.001
	along /= length
	var hint := Vector3.RIGHT if absf(along.y) > 0.95 else Vector3.UP
	var e := hint.cross(along).normalized()
	var f := along.cross(e)
	var sides: int = options.get("sides", 6)
	if not options.get("keep", false):
		start(paint, role, options)
		if not on_the_boat and role != Role.PERSON and maxf(r1, r2) < THIN_TUBE:
			_thin = true
	var thick := 1.0 if options.get("exact", false) or _thin else THICKEN
	var around := maxf(r1, r2) * 6.283
	var first := -1
	for end in 2:
		for i in sides + 1:
			var g := float(i) / sides * TURN
			var n := e * cos(g) + f * sin(g)
			var index := vertex((b if end else a) + n * (r2 if end else r1) * thick, (n + along * (r1 - r2) / length).normalized(),
				float(i) / sides * around, end * length, around, length)
			first = index if first < 0 else first
	for i in sides:
		quad(first + i, first + i + 1, first + sides + 2 + i, first + sides + 1 + i)
	if options.get("open", false) or maxf(r1, r2) <= 0.05:
		return
	for end in 2:
		var r := (r2 if end else r1) * thick
		if r < 0.01:
			continue
		var at := b if end else a
		var n := along * (1.0 if end else -1.0)
		var centre := vertex(at, n, r, r, 2.0 * r, 2.0 * r)
		var last := -1
		for i in sides + 1:
			var g := float(i) / sides * TURN
			var rim := vertex(at + e * cos(g) * r + f * sin(g) * r, n, r + cos(g) * r, r + sin(g) * r, 2.0 * r, 2.0 * r)
			if last >= 0:
				if end:
					triangle(centre, last, rim)
				else:
					triangle(centre, rim, last)
			last = rim

func pillar(at: Vector3, r1: float, r2: float, height: float, paint: String, role := Role.METAL, options := {}) -> void:
	tube(at, at + Vector3(0, height, 0), r1, r2, paint, role, options)

# options: sides, lump (how uneven), sway, random
func ball(at: Vector3, radii: Vector3, paint: String, role := Role.LEAF, options := {}) -> void:
	var around: int = options.get("sides", 7)
	var down := maxi(4, around - 2) if options.has("sides") else 5
	var lump: float = options.get("lump", 0.0)
	start(paint, role, options)
	var phase := rng.next() * 9.0
	var first := -1
	for j in down + 1:
		for i in around + 1:
			var t := float(j) / down * PI
			var g := float(i) / around * TURN
			var n := Vector3(sin(t) * cos(g), cos(t), sin(t) * sin(g))
			var k := 1.0 + lump * sin(n.x * 5.0 + phase) * sin(n.y * 6.0 + phase * 2.0) * cos(n.z * 5.0 + phase)
			var index := vertex(at + n * radii * k, n, float(i) / around * radii.x * 6.0, float(j) / down * radii.y * 3.0,
				radii.x * 6.0, radii.y * 3.0)
			first = index if first < 0 else first
	for j in down:
		for i in around:
			var q := first + j * (around + 1) + i
			quad(q, q + 1, q + around + 2, q + around + 1)

static func along_cable(a: Vector3, b: Vector3, sag: float, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)

func cable(a: Vector3, b: Vector3, sag: float, radius := 0.03, paint := "cable", pieces := 12) -> void:
	# Far cables are drawn a little thicker, or they would vanish from the walkway
	radius = maxf(radius, (22.0 - (frame() * a).z) * 0.0009) * CABLE_SCALE
	start(paint, Role.CABLE)
	var from := a
	for i in range(1, pieces + 1):
		var to := along_cable(a, b, sag, float(i) / pieces)
		tube(from, to, radius, radius, paint, Role.CABLE, {"sides": 3, "keep": true, "open": true})
		from = to

# Cloth hanging from its top edge at `at`, its width along local x. kind: sheet, shirt or trousers
func cloth(at: Vector3, width: float, height: float, paint: String, options := {}) -> void:
	push(at.x, at.y, at.z, options.get("turn_y", 0.0))
	start(paint, Role.CLOTH)
	var sway: float = options.get("sway", 1.0)
	match options.get("kind", "sheet"):
		"shirt":
			_panel(0.0, 0.0, width * 0.62, height, sway)
			_panel(-width * 0.4, -0.02, width * 0.3, height * 0.45, sway)
			_panel(width * 0.4, -0.02, width * 0.3, height * 0.45, sway)
		"trousers":
			_panel(0.0, 0.0, width * 0.6, height * 0.3, sway)
			_panel(-width * 0.17, -height * 0.28, width * 0.25, height * 0.72, sway)
			_panel(width * 0.17, -height * 0.28, width * 0.25, height * 0.72, sway)
		_:
			_panel(0.0, 0.0, width, height, sway)
	pop()

func _panel(x: float, y: float, width: float, height: float, sway: float) -> void:
	const CELLS := 4
	var first := -1
	for j in CELLS + 1:
		for i in CELLS + 1:
			var v := float(j) / CELLS
			var u := float(i) / CELLS
			var fold := sin(u * 9.0 + _random * 9.0) * 0.05 * (0.3 + v)
			var index := vertex(Vector3(x + (u - 0.5) * width * (1.0 - 0.06 * v), y - v * height, fold),
				Vector3(cos(u * 9.0 + _random * 9.0) * -0.4, 0, 1).normalized(), u * width, v * height, width, height,
				(v * height - y) * sway)
			first = index if first < 0 else first
	for j in CELLS:
		for i in CELLS:
			var q := first + j * (CELLS + 1) + i
			quad(q, q + CELLS + 1, q + CELLS + 2, q + 1)

func lamp(at: Vector3, size := 0.13, paint := "lamp", power := 1.0) -> void:
	ball(at, Vector3(size, size * 1.2, size), paint, Role.LAMP, {"sides": 6})
	glow(at, paint, power * 1.5, _random)

# --- Out ---

# The part's mesh. Its custom channel carries role, signed id, random and sway.
func mesh_of(part_name: String) -> ArrayMesh:
	var part: Part = parts[part_name]
	var extra := PackedByteArray()
	extra.resize(part.extra.size() * 2)
	for i in part.extra.size():
		extra.encode_half(i * 2, part.extra[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = part.points
	arrays[Mesh.ARRAY_NORMAL] = part.normals
	arrays[Mesh.ARRAY_COLOR] = part.colours
	arrays[Mesh.ARRAY_TEX_UV] = part.uvs
	arrays[Mesh.ARRAY_TEX_UV2] = part.sizes
	arrays[Mesh.ARRAY_CUSTOM0] = extra
	arrays[Mesh.ARRAY_INDEX] = _facing_out(part)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh

# Triangles wound the way Godot expects (clockwise from the front), whichever way the shape was poured
# Every part built so far, ready to put in a scene
func to_pieces(surface: Material) -> Array[WardPiece]:
	var made: Array[WardPiece] = []
	for part_name: String in parts:
		var part: Part = parts[part_name]
		if part.points.is_empty():
			continue
		var piece := WardPiece.new()
		piece.name = part_name
		piece.mesh = mesh_of(part_name)
		piece.material_override = surface
		piece.glows = part.glows
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.extra_cull_margin = 1.0
		piece.transform = part.frame
		made.append(piece)
	return made

static func _facing_out(part: Part) -> PackedInt32Array:
	var turned := part.indices.duplicate()
	for i in range(0, turned.size(), 3):
		var a := turned[i]
		var b := turned[i + 1]
		var c := turned[i + 2]
		var face := (part.points[b] - part.points[a]).cross(part.points[c] - part.points[a])
		if face.dot(part.normals[a] + part.normals[b] + part.normals[c]) > 0.0:
			turned[i + 1] = c
			turned[i + 2] = b
	return turned
