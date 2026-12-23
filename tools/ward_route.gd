class_name WardRoute
extends RefCounted
# Finds ways about the ward, for tools and tests: by tug between two places, and on foot over decks, doors and ladders

const WATER_STEP := 1.0
const DECK_STEP := 0.25
const STRIDE_PARTS := 4
const TUG_ROOM := 2.2
const CLOSE_TO_WALLS := 4.5
const INSIDE_A_RING := 0.7
const CLOSE_ENOUGH := 0.3
const ROUND := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

static var _water: AStarGrid2D

static func by_water(from: Vector2, to: Vector2) -> Array[Vector2]:
	var grid := _water_grid()
	var ids := grid.get_id_path(_free_cell(grid, from), _free_cell(grid, to))
	var turns: Array[Vector2] = []
	var here := from
	var last := from
	for id in ids:
		var p := grid.get_point_position(id)
		if not _is_clear_run(here, p) and last != here:
			turns.append(last)
			here = last
		last = p
	return turns

static func _is_clear_run(a: Vector2, b: Vector2, room := TUG_ROOM) -> bool:
	var steps := ceili(a.distance_to(b) / 0.5)
	for i in range(1, steps + 1):
		if WardPlaces.clearance(a.lerp(b, float(i) / steps)) < room:
			return false
	return true

static func _water_grid() -> AStarGrid2D:
	if _water != null:
		return _water
	_water = AStarGrid2D.new()
	_water.region = Rect2i(WardPlaces.LIMIT)
	_water.cell_size = Vector2.ONE * WATER_STEP
	_water.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_water.update()
	for x in range(_water.region.position.x, _water.region.end.x):
		for y in range(_water.region.position.y, _water.region.end.y):
			var room := WardPlaces.clearance(Vector2(x, y) * WATER_STEP)
			_water.set_point_solid(Vector2i(x, y), room < TUG_ROOM)
			_water.set_point_weight_scale(Vector2i(x, y), 1.0 + maxf(CLOSE_TO_WALLS - room, 0.0))
	return _water

static func _free_cell(grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var middle := Vector2i((p / WATER_STEP).round())
	var nearest := middle
	var best := INF
	for x in range(-5, 6):
		for y in range(-5, 6):
			var cell := middle + Vector2i(x, y)
			var away := grid.get_point_position(cell).distance_to(p) if grid.is_in_boundsv(cell) else INF
			if away < best and not grid.is_point_solid(cell) and _is_clear_run(p, grid.get_point_position(cell), 0.0):
				nearest = cell
				best = away
	return nearest

# Somewhere roomy the tug can lie within reach of p, out of every fishing ring and mooring if there's anywhere that is
static func hailing_place(p: Vector3, reach: float, ring: float) -> Vector3:
	const CROWDED := 20.0
	var flat := Vector2(p.x, p.z)
	var best := Vector3.INF
	var most := -INF
	for x in range(-8, 9):
		for y in range(-8, 9):
			var at := flat.round() + Vector2(x, y)
			if at.distance_to(flat) > reach - INSIDE_A_RING or WardPlaces.clearance(at) < TUG_ROOM:
				continue
			var worth := minf(WardPlaces.clearance(at), CLOSE_TO_WALLS)
			for s: Vector3 in WardPlaces.SPOTS.values():
				worth -= CROWDED if Vector2(s.x, s.z).distance_to(at) < ring + INSIDE_A_RING else 0.0
			for d: Dictionary in WardPlaces.DOCKS.values():
				worth -= CROWDED if Vector2(d.barge.x, d.barge.z).distance_to(at) < Ashore.DOCK_RADIUS + INSIDE_A_RING else 0.0
			if worth > most:
				most = worth
				best = Vector3(at.x, 0, at.y)
	return best

# --- On foot ---

# Everywhere a walker can get to from here: each cell with the one before it and the link it was reached by
static func reachable(decks: WardDecks, from: Vector3, by_links := true) -> Dictionary:
	var start := _cell(from)
	var seen := {start: {"at": from, "before": start, "link": {}}}
	var edge: Array[Vector3i] = [start]
	var next := 0
	while next < edge.size():
		var cell := edge[next]
		next += 1
		var here: Vector3 = seen[cell].at
		for way: Vector2i in ROUND:
			var there := _stride(decks, here, Vector2(way) * DECK_STEP)
			if there != Vector3.INF:
				_visit(seen, edge, there, cell, {})
		var link := decks.link_near(here) if by_links else {}
		if not link.is_empty() and here.distance_to(link.at) < CLOSE_ENOUGH * 2.0:
			_visit(seen, edge, link.to, cell, link)
	return seen

# A walker's step takes a few centimetres a frame, so every one of them has to be somewhere to stand
static func _stride(decks: WardDecks, from: Vector3, step: Vector2) -> Vector3:
	var at := from
	for i in range(1, STRIDE_PARTS + 1):
		decks.near_y = at.y
		var p := Vector2(from.x, from.z) + step * (float(i) / STRIDE_PARTS)
		if not decks.can_stand(p, Walker.RADIUS):
			return Vector3.INF
		at = Vector3(p.x, decks.floor_at(p), p.y)
	return at

static func _visit(seen: Dictionary, edge: Array[Vector3i], at: Vector3, before: Vector3i, link: Dictionary) -> void:
	var cell := _cell(at)
	if not seen.has(cell):
		seen[cell] = {"at": at, "before": before, "link": link}
		edge.append(cell)

static func _cell(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / DECK_STEP), roundi(p.y), roundi(p.z / DECK_STEP))

# The steps from here to within reach of there: [{at, link}], where a link is taken from where the last step ends. Empty if there's no way.
static func on_foot(decks: WardDecks, from: Vector3, to: Vector3, reach := CLOSE_ENOUGH) -> Array[Dictionary]:
	return way_through(reachable(decks, from), to, reach)

# The same, through somewhere already explored
static func way_through(seen: Dictionary, to: Vector3, reach := CLOSE_ENOUGH) -> Array[Dictionary]:
	var goal: Variant = null
	var best := reach
	for cell: Vector3i in seen:
		var away: float = seen[cell].at.distance_to(to)
		if away < best:
			best = away
			goal = cell
	var steps: Array[Dictionary] = []
	if goal == null:
		return steps
	var at: Vector3i = goal
	while seen[at].before != at:
		steps.push_front(seen[at])
		at = seen[at].before
	return steps
