class_name WardWater
extends RefCounted
# The water as a hull finds it: everything drawn between the keel and the top of the mast, laid flat on a grid, and how
# far each patch of water is from the nearest of it. Checked against what WardPlaces tells the tug.

const Role := WardPalette.Role
const CELL := 0.25
const KEEL := -0.95
const MAST := 4.7  # The funnel and mast stand higher, but down the middle
const PASSES := [Role.LEAF, Role.CLOTH, Role.CABLE, Role.NEON, Role.LAMP]

var area: Rect2
var size: Vector2i
var nearest: Array[Vector2i] = []  # The blocked cell closest to each one
var what := {}  # Blocked cell -> the part in it

func _init(solids: WardSolids) -> void:
	area = WardPlaces.LIMIT.grow(3.0)
	size = Vector2i((area.size / CELL).ceil())
	for shape in solids.shapes:
		if shape.role not in PASSES and shape.box.position.y < MAST and shape.box.end.y > KEEL:
			_lay_flat(shape)
	_spread()

func _lay_flat(shape: WardSolids.Shape) -> void:
	for i in range(0, shape.triangles.size(), 3):
		var corners := PackedVector3Array([shape.triangles[i], shape.triangles[i + 1], shape.triangles[i + 2]])
		corners = Geometry3D.clip_polygon(corners, Plane(Vector3.UP, MAST))
		if corners.is_empty():
			continue
		corners = Geometry3D.clip_polygon(corners, Plane(Vector3.DOWN, -KEEL))
		if corners.is_empty():
			continue
		for n in corners.size():
			_draw(corners[n], corners[(n + 1) % corners.size()], shape.part)
		for n in range(1, corners.size() - 1):
			_draw(corners[0], (corners[n] + corners[n + 1]) / 2.0, shape.part)

func _draw(a: Vector3, b: Vector3, part: String) -> void:
	var steps := maxi(1, ceili(a.distance_to(b) / (CELL * 0.7)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		what[cell_at(Vector2(p.x, p.z))] = part

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - area.position) / CELL).floor())

func middle_of(cell: Vector2i) -> Vector2:
	return area.position + (Vector2(cell) + Vector2.ONE * 0.5) * CELL

func _spread() -> void:
	const FAR := Vector2i(100000, 100000)
	nearest.resize(size.x * size.y)
	nearest.fill(FAR)
	for cell: Vector2i in what:
		if Rect2i(Vector2i.ZERO, size).has_point(cell):
			nearest[cell.y * size.x + cell.x] = cell
	for sweep in 2:
		for y in size.y:
			var row := y if sweep == 0 else size.y - 1 - y
			var step := -1 if sweep == 0 else 1
			for x in size.x:
				_take(Vector2i(x, row), Vector2i(-1, 0))
				_take(Vector2i(x, row), Vector2i(0, step))
				_take(Vector2i(x, row), Vector2i(-1, step))
				_take(Vector2i(x, row), Vector2i(1, step))
			for x in range(size.x - 1, -1, -1):
				_take(Vector2i(x, row), Vector2i(1, 0))

func _take(cell: Vector2i, way: Vector2i) -> void:
	var from := cell + way
	if from.x < 0 or from.y < 0 or from.x >= size.x or from.y >= size.y:
		return
	var theirs := nearest[from.y * size.x + from.x]
	if (theirs - cell).length_squared() < (nearest[cell.y * size.x + cell.x] - cell).length_squared():
		nearest[cell.y * size.x + cell.x] = theirs

# How far a point on the water is from the nearest thing drawn there
func room(p: Vector2) -> float:
	var cell := cell_at(p)
	if not Rect2i(Vector2i.ZERO, size).has_point(cell):
		return 0.0
	return middle_of(nearest[cell.y * size.x + cell.x]).distance_to(p) - CELL * 0.5

func part_near(p: Vector2) -> String:
	var cell := cell_at(p)
	return what.get(nearest[cell.y * size.x + cell.x], "")

# How wide a way is where it's narrowest, and where that is. Measured straight across it, bank to bank.
func narrowest(by: Array) -> Dictionary:
	const STEP := 0.5
	var least := {"width": INF, "at": Vector2.ZERO}
	for n in by.size() - 1:
		var from: Vector2 = by[n]
		var to: Vector2 = by[n + 1]
		var across := (to - from).normalized().orthogonal()
		var steps := ceili(from.distance_to(to) / STEP)
		for i in steps + 1:
			var p := from.lerp(to, float(i) / steps)
			var width := _reach(p, across) + _reach(p, -across)
			if width < least.width:
				least = {"width": width, "at": p}
	return least

func _reach(from: Vector2, way: Vector2) -> float:
	const FAR := 12.0
	var gone := 0.0
	while gone < FAR:
		var free := room(from + way * gone)
		if free < 0.08:
			return gone
		gone += maxf(free, 0.05)
	return FAR

# The most room within a few metres of a point: enough to turn end for end when it's more than half the tug's length
func turning_room(near: Vector2, within := 4.0) -> float:
	var most := 0.0
	for x in range(-8, 9):
		for y in range(-8, 9):
			var off := Vector2(x, y) * 0.5
			if off.length() <= within:
				most = maxf(most, room(near + off))
	return most

# Places too tight for a route but open enough to look like a way through: water with something close on two opposite
# sides. [{at, width}], the widest of each group
func tempting_gaps(widest: float, narrowest_gap: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var p := middle_of(Vector2i(x, y))
			var free := room(p)
			if free * 2.0 > widest or _is_indoors(p):
				continue
			var toward := middle_of(nearest[y * size.x + x]) - p
			var ahead := p - toward.normalized() * CELL * 2.0
			if not Rect2i(Vector2i.ZERO, size).has_point(cell_at(ahead)):
				continue
			var beyond := middle_of(nearest[cell_at(ahead).y * size.x + cell_at(ahead).x]) - ahead
			var width := _reach(p, toward.normalized()) + _reach(p, -toward.normalized())
			if toward.normalized().dot(beyond.normalized()) < -0.85 and width < widest and width > narrowest_gap:
				found.append({"at": p, "width": width, "between": part_near(p) + " and " + part_near(ahead)})
	return found

static func _is_indoors(p: Vector2) -> bool:
	return WardPlaces.wall_clearance(Vector3(p.x, 0, p.y)) < 0.3

# Where the tug's own idea of the banks and the drawn ones part company: things it would sail through, and water it
# can't go in for no reason you could see
func disagreements(slack := 0.45) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var p := middle_of(Vector2i(x, y))
			if _is_indoors(p) or not WardPlaces.LIMIT.grow(-2.0).has_point(p):
				continue
			var told := WardPlaces.clearance(p)
			var drawn := room(p)
			if told > 0.0 and drawn < told - slack and drawn < WardPlaces.HULL_RADIUS:
				found.append({"kind": "sails through", "at": p, "what": part_near(p), "by": told - drawn})
			elif told < 0.0 and drawn > 1.9:
				found.append({"kind": "unseen wall", "at": p, "what": part_near(p), "by": drawn - told})
	return found
