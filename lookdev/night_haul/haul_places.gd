class_name HaulPlaces
extends RefCounted
# Where things can lie: open water the tug can sail to from home, with room round it to stop and none on top of another

const ROOM := 7.0
const APART := 48.0
const GRID := 9.0
const CELL := 3.0  # Of the water she can sail
const NEAREST := 70.0  # From home
const OFF_ROUTE := Vector2(10.0, 85.0)  # Metres either side of the way to the lantern
const SHALLOW := -4.9  # A roof higher than this would show under the still water
const REGION := Rect2(-620, -70, 680, 340)

var all: Array[Vector2] = []
var _map: NightMap
var _sailed := {}  # Cells she can get to

func _init(map: NightMap) -> void:
	_map = map
	_sail_everywhere()
	var shallow: Array[PackedVector2Array] = []
	for building: Dictionary in map.data.buildings:
		if building.top > SHALLOW and building.top <= -NightMap.DRAUGHT:
			shallow.append(NightMap.shape_of(building.shape))
	var route := PackedVector2Array()
	for p: Array in map.data.route:
		route.append(NightMap.point(p))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for x in range(floori(REGION.position.x / GRID), ceili(REGION.end.x / GRID)):
		for y in range(floori(REGION.position.y / GRID), ceili(REGION.end.y / GRID)):
			var at := (Vector2(x, y) + Vector2(rng.randf(), rng.randf()) * 0.6) * GRID
			if at.length() < NEAREST or not can_sail_to(at) or map.clearance(at) < ROOM:
				continue
			var off := _off_route(at, route)
			if off < OFF_ROUTE.x or off > OFF_ROUTE.y or all.any(func(other: Vector2) -> bool: return other.distance_to(at) < APART):
				continue
			if shallow.all(func(shape: PackedVector2Array) -> bool: return NightMap._outside(shape, at) > 6.0):
				all.append(at)

# A night's worth, spread from near home to far out, in a new order each time
func deal(rng: RandomNumberGenerator, count: int) -> Array[Vector2]:
	var outward := all.duplicate()
	outward.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	var dealt: Array[Vector2] = []
	for i in count:
		@warning_ignore("integer_division")
		dealt.append(outward[rng.randi_range(i * outward.size() / count, (i + 1) * outward.size() / count - 1)])
	return dealt

func can_sail_to(at: Vector2) -> bool:
	return _sailed.has(_cell(at))

static func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).round())

func _sail_everywhere() -> void:
	_sailed[Vector2i.ZERO] = true
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	while not todo.is_empty():
		var from: Vector2i = todo.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := from + step
			var at := Vector2(to) * CELL
			if not _sailed.has(to) and REGION.has_point(at) and _map.clearance(at) > WardPlaces.HULL_RADIUS:
				_sailed[to] = true
				todo.append(to)

# The way from one place to another over the water she can sail, or nothing
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i((REGION.position / CELL).floor(), (REGION.size / CELL).ceil())
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(grid.region.position.x, grid.region.end.x):
		for y in range(grid.region.position.y, grid.region.end.y):
			var cell := Vector2i(x, y)
			grid.set_point_solid(cell, not _sailed.has(cell))
	return grid.get_point_path(_cell(from), _cell(to))

static func _off_route(at: Vector2, route: PackedVector2Array) -> float:
	var nearest := INF
	for i in route.size() - 1:
		nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, route[i], route[i + 1])))
	return nearest
