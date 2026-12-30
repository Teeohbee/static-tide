class_name HaulPlaces
extends RefCounted
# Where things can lie: open water the tug can sail to from home, with room round it to stop and none on top of another

const ROOM := 7.0
const APART := 48.0
const GRID := 9.0
const CELL := 3.0  # Of the water she can sail
const NEAREST := 70.0  # From home
const OFF_ROUTE := Vector2(10.0, 85.0)  # Metres either side of the way to the lantern
const BY_A_LIGHT := Vector2(16.0, 44.0)  # From a landmark, for the finds that lie near one
const BY_LIGHTS := 2  # Of a night's finds
const FIRST_OUT := 1.05  # 1 is an even spread, and less puts more of them far from home
const FAR_OUT := 0.62  # After the first night
const SHALLOW := -4.9  # A roof higher than this would show under the still water
const OFF_THE_LIGHTS := 9.0  # Metres of plain dark water between still water and what's lit below
const REGION := Rect2(-620, -70, 680, 340)

var all: Array[Vector2] = []
var by_lights: Array[Vector2] = []
var _map: NightMap
var _sailed := {}  # Cells she can get to

func _init(map: NightMap) -> void:
	_map = map
	_sail_everywhere()
	var shallow: Array[PackedVector2Array] = []
	for building: Dictionary in map.data.buildings:
		if building.top > SHALLOW and building.top <= -NightMap.DRAUGHT:
			shallow.append(NightMap.shape_of(building.shape))
	var lit := NightLandmarks.sunken_ground()
	var route := PackedVector2Array()
	for p: Array in map.data.route:
		route.append(NightMap.point(p))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var open: Array[Vector2] = []
	for x in range(floori(REGION.position.x / GRID), ceili(REGION.end.x / GRID)):
		for y in range(floori(REGION.position.y / GRID), ceili(REGION.end.y / GRID)):
			var at := (Vector2(x, y) + Vector2(rng.randf(), rng.randf()) * 0.6) * GRID
			if at.length() < NEAREST or not can_sail_to(at) or map.clearance(at) < ROOM:
				continue
			if shallow.all(func(shape: PackedVector2Array) -> bool: return NightMap.outside(shape, at) > 6.0) and lit.all(func(ground: PackedVector2Array) -> bool: return NightMap.outside(ground, at) > OFF_THE_LIGHTS):
				open.append(at)
	for at in open:
		if _is_by_a_light(at) and _is_clear_of_the_rest(at):
			all.append(at)
			by_lights.append(at)
	for at in open:
		var off := _off_route(at, route)
		if off >= OFF_ROUTE.x and off <= OFF_ROUTE.y and _is_clear_of_the_rest(at):
			all.append(at)

func _is_clear_of_the_rest(at: Vector2) -> bool:
	return all.all(func(other: Vector2) -> bool: return other.distance_to(at) >= APART)

static func _is_by_a_light(at: Vector2) -> bool:
	return NightLandmarks.ALL.any(func(light: Vector2) -> bool:
		return light.distance_to(at) > BY_A_LIGHT.x and light.distance_to(at) < BY_A_LIGHT.y)

# A night's worth, near to far, in a new order, some by the lights: the first night's nearest is, so there's something to give back
func deal(rng: RandomNumberGenerator, count: int, is_first: bool) -> Array[Vector2]:
	var outward := all.duplicate()
	outward.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	var starts := func(i: int) -> int: return roundi(pow(float(i) / count, FIRST_OUT if is_first else FAR_OUT) * outward.size())
	var stretches: Array[Array] = []
	for i in count:
		stretches.append(outward.slice(starts.call(i), starts.call(i + 1)))
	var by_a_light := {}  # Stretch -> the place chosen in it
	var nearest_lit := stretches[0].filter(func(at: Vector2) -> bool: return at in by_lights)
	if is_first and not nearest_lit.is_empty():
		by_a_light[0] = nearest_lit[0]
	while by_a_light.size() < BY_LIGHTS:
		var at := by_lights[rng.randi_range(0, by_lights.size() - 1)]
		by_a_light[stretches.find_custom(func(stretch: Array) -> bool: return at in stretch)] = at
	var dealt: Array[Vector2] = []
	for i in count:
		var dark := stretches[i].filter(func(at: Vector2) -> bool: return at not in by_lights)
		var from: Array = [by_a_light[i]] if i in by_a_light else stretches[i] if dark.is_empty() else dark
		dealt.append(from[rng.randi_range(0, from.size() - 1)])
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
			if not _sailed.has(to) and REGION.has_point(at) and _map.clearance(at) > BargeHull.RADIUS:
				_sailed[to] = true
				todo.append(to)

static func _off_route(at: Vector2, route: PackedVector2Array) -> float:
	var nearest := INF
	for i in route.size() - 1:
		nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, route[i], route[i + 1])))
	return nearest
