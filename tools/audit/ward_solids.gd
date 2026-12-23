class_name WardSolids
extends RefCounted
# The ward as it's drawn, taken apart into its shapes (box, tube, ball...), so checks can ask what touches what,
# what's underfoot and what sticks out over the water. Read from the baked scenes, not from the plan.

const Role := WardPalette.Role
const LIGHT := [Role.LEAF, Role.CLOTH, Role.CABLE, Role.NEON, Role.LAMP]  # Hangs off things; nothing hangs off it
const CELL := 2.0
const SKIPPED := ["Tug", "CityWall", "CityTowers", "CityFront", "CityCrowd", "Wheel", "Tram1", "Tram2", "Tram3", "Airship", "Carriage", "Fan"]

class Shape:
	var part := ""
	var role := 0
	var box := AABB()
	var pieces: Array[PackedVector3Array] = []  # Each one convex
	var boxes: Array[AABB] = []
	var axes: Array[PackedVector3Array] = []
	var triangles := PackedVector3Array()

	func is_light() -> bool:
		return role in LIGHT

	func middle() -> Vector3:
		return box.get_center()

var shapes: Array[Shape] = []
var _cells := {}  # Vector3i -> shape numbers

static func of_the_ward() -> WardSolids:
	var solids := WardSolids.new()
	var ward_set: WardSet = (load("res://world_v2/ward_set.tscn") as PackedScene).instantiate()
	for piece in ward_set.get_children():
		if piece is MeshInstance3D and piece.name not in SKIPPED and piece.name != "Boathook":
			var at: Transform3D = piece.transform
			if piece.name == "Turbine":
				at = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), WardSet.TURBINE)
			solids.add(piece.mesh, at, piece.name)
	ward_set.free()
	for spot: String in WardPlaces.SPOTS:
		var mark: MeshInstance3D = (load("res://world_v2/parts/baked/mark_%s.tscn" % spot) as PackedScene).instantiate()
		solids.add(mark.mesh, Transform3D(Basis(Vector3.UP, WardPlaces.LANDMARK_TURNS.get(spot, 0.0)), WardPlaces.LANDMARKS[spot]), "Mark" + spot.capitalize())
		mark.free()
	return solids

func add(mesh: Mesh, at: Transform3D, part: String) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var extra: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
	var shape_of := PackedInt32Array()
	shape_of.resize(points.size())
	var last_id := -1.0
	var starts: Array[int] = []
	for i in points.size():
		points[i] = at * points[i]
		var id := absf(extra.decode_half(i * 8 + 2))
		if id != last_id:
			starts.append(i)
			last_id = id
		shape_of[i] = shapes.size() + starts.size() - 1
	var first := shapes.size()
	for n in starts.size():
		var from := starts[n]
		var to := starts[n + 1] if n + 1 < starts.size() else points.size()
		shapes.append(_shape(points.slice(from, to), normals.slice(from, to), at.basis, roundi(extra.decode_half(from * 8)), part))
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size(), 3):
		shapes[shape_of[indices[i]]].triangles.append_array([points[indices[i]], points[indices[i + 1]], points[indices[i + 2]]])
	for n in range(first, shapes.size()):
		for cell in _cells_of(shapes[n].box):
			if not _cells.has(cell):
				_cells[cell] = PackedInt32Array()
			_cells[cell].append(n)

static func _shape(points: PackedVector3Array, normals: PackedVector3Array, turned: Basis, role: int, part: String) -> Shape:
	var shape := Shape.new()
	shape.part = part
	shape.role = role
	var size := points.size()
	if role == Role.CABLE and points.size() > 14:
		size = 8
	elif role == Role.NEON:
		size = 12
	elif role == Role.CLOTH and points.size() % 25 == 0:
		size = 25
	for from in range(0, points.size(), size):
		var piece := points.slice(from, from + size)
		var box := AABB(piece[0], Vector3.ZERO)
		for p in piece:
			box = box.expand(p)
		shape.pieces.append(piece)
		shape.boxes.append(box)
		shape.axes.append(_axes(normals.slice(from, from + size), turned))
		shape.box = box if from == 0 else shape.box.merge(box)
	return shape

static func _axes(normals: PackedVector3Array, turned: Basis) -> PackedVector3Array:
	var axes := PackedVector3Array()
	for n in normals:
		var axis := (turned * n).normalized()
		if axis.length_squared() < 0.5:
			continue
		var is_new := true
		for known in axes:
			if absf(known.dot(axis)) > 0.985:
				is_new = false
				break
		if is_new:
			axes.append(axis)
	return axes

static func _cells_of(box: AABB) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	var from := Vector3i((box.position / CELL).floor())
	var to := Vector3i((box.end / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for z in range(from.z, to.z + 1):
				cells.append(Vector3i(x, y, z))
	return cells

func near(box: AABB) -> PackedInt32Array:
	var found := {}
	for cell in _cells_of(box):
		for n: int in _cells.get(cell, PackedInt32Array()):
			if shapes[n].box.intersects(box):
				found[n] = true
	return PackedInt32Array(found.keys())

# How far apart two convex lumps are, along whichever way parts them best; below zero when they overlap
static func apart(a: PackedVector3Array, b: PackedVector3Array, a_axes: PackedVector3Array, b_axes: PackedVector3Array, enough: float) -> float:
	var best := -INF
	var ways := a_axes + b_axes + PackedVector3Array([Vector3.RIGHT, Vector3.UP, Vector3.BACK])
	for i in mini(3, a_axes.size()):
		for j in mini(3, b_axes.size()):
			var across := a_axes[i].cross(b_axes[j])
			if across.length_squared() > 0.01:
				ways.append(across.normalized())
	for way in ways:
		var a_low := INF
		var a_high := -INF
		var b_low := INF
		var b_high := -INF
		for p in a:
			var d := p.dot(way)
			a_low = minf(a_low, d)
			a_high = maxf(a_high, d)
		for p in b:
			var d := p.dot(way)
			b_low = minf(b_low, d)
			b_high = maxf(b_high, d)
		best = maxf(best, maxf(b_low - a_high, a_low - b_high))
		if best > enough:
			return best
	return best

static func touch(a: Shape, b: Shape, slack: float) -> bool:
	for i in a.pieces.size():
		var reach := a.boxes[i].grow(slack)
		for j in b.pieces.size():
			if reach.intersects(b.boxes[j]) and apart(a.pieces[i], b.pieces[j], a.axes[i], b.axes[j], slack) <= slack:
				return true
	return false

# What a lump of space runs into, deeper than depth
func inside(points: PackedVector3Array, axes: PackedVector3Array, depth: float, light := false) -> Array[Shape]:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	var found: Array[Shape] = []
	for n in near(box):
		var shape := shapes[n]
		if shape.is_light() and not light:
			continue
		for i in shape.pieces.size():
			if shape.boxes[i].intersects(box) and apart(points, shape.pieces[i], axes, shape.axes[i], -depth) < -depth:
				found.append(shape)
				break
	return found

# The highest thing to stand on between two heights, at one point: NAN if there's nothing
func floor_under(p: Vector2, low: float, high: float) -> float:
	var best := NAN
	for n in near(AABB(Vector3(p.x, low, p.y), Vector3(0, high - low, 0)).grow(0.001)):
		var shape := shapes[n]
		if shape.is_light():
			continue
		for i in range(0, shape.triangles.size(), 3):
			var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(p.x, high, p.y), Vector3(p.x, low, p.y),
				shape.triangles[i], shape.triangles[i + 1], shape.triangles[i + 2])
			if hit != null and (is_nan(best) or hit.y > best):
				best = hit.y
	return best

# Every shape nothing holds up. What starts in the water stands in it or floats on it.
func unsupported(slack := 0.07) -> Array[Shape]:
	const WATER := 0.05
	var held := PackedByteArray()
	held.resize(shapes.size())
	var edge: Array[int] = []
	for n in shapes.size():
		if shapes[n].box.position.y < WATER and not shapes[n].is_light():
			held[n] = 1
			edge.append(n)
	while not edge.is_empty():
		var n: int = edge.pop_back()
		var holder := shapes[n]
		for other in near(holder.box.grow(slack)):
			var shape := shapes[other]
			if held[other] or (holder.is_light() and not _hangs_from(shape, holder)):
				continue
			if touch(holder, shape, slack):
				held[other] = 1
				edge.append(other)
	var loose: Array[Shape] = []
	for n in shapes.size():
		if not held[n]:
			loose.append(shapes[n])
	return loose

static func _hangs_from(shape: Shape, holder: Shape) -> bool:
	const HOOK := 1.2
	if holder.role == Role.CABLE and shape.box.size.length() < HOOK:
		return true
	return shape.is_light() and (holder.role != Role.CLOTH) and (holder.role != Role.NEON or shape.role == Role.NEON)

# Cable ends with nothing within reach to be tied to
func loose_ends(reach := 0.3) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for shape in shapes:
		if shape.role != Role.CABLE:
			continue
		var first: PackedVector3Array = shape.pieces[0]
		var last: PackedVector3Array = shape.pieces[-1]
		var half := first.size() >> 1
		for end: Vector3 in [_mean(first.slice(0, half)), _mean(last.slice(last.size() - half))]:
			if end.y < 0.05:
				continue
			var knot := AABB(end, Vector3.ZERO).grow(0.02)
			var corners := PackedVector3Array()
			for i in 8:
				corners.append(knot.get_endpoint(i))
			var is_tied := false
			for n in near(knot.grow(reach)):
				var other := shapes[n]
				if other == shape or other.is_light() and other.role != Role.CABLE:
					continue
				for i in other.pieces.size():
					if other.boxes[i].grow(reach).intersects(knot) and apart(corners, other.pieces[i], PackedVector3Array(), other.axes[i], reach) <= reach:
						is_tied = true
						break
				if is_tied:
					break
			if not is_tied:
				found.append({"shape": shape, "at": end})
	return found

static func _mean(points: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in points:
		sum += p
	return sum / points.size()
