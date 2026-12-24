class_name Spots
extends RefCounted
# Where things can lie: open water the tug can reach, with nothing standing up through the room they lie in

const ROOM_NEEDED := 7.0
const APART := 48.0
const GRID := 9.0
const OFF_ROUTE := Vector2(10.0, 85.0)

var places: Array[Vector2] = []

func _init(map: NightMap) -> void:
	var shallow: Array[PackedVector2Array] = []
	for building: Dictionary in map.data.buildings:
		if building.top > ThingsKit.BOTTOM - 0.2 and building.top <= -NightMap.DRAUGHT:
			shallow.append(NightMap.shape_of(building.shape))
	var route := PackedVector2Array()
	for p: Array in map.data.route:
		route.append(NightMap.point(p))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for x in range(-64, 6):
		for y in range(-6, 28):
			var at := (Vector2(x, y) + Vector2(rng.randf(), rng.randf()) * 0.6) * GRID
			var off := _off_route(at, route)
			if off < OFF_ROUTE.x or off > OFF_ROUTE.y or at.length() < 60.0 or map.clearance(at) < ROOM_NEEDED:
				continue
			if places.any(func(other: Vector2) -> bool: return other.distance_to(at) < APART):
				continue
			if shallow.all(func(shape: PackedVector2Array) -> bool: return NightMap._outside(shape, at) > 6.0):
				places.append(at)

static func _off_route(at: Vector2, route: PackedVector2Array) -> float:
	var nearest := INF
	for i in route.size() - 1:
		nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, route[i], route[i + 1])))
	return nearest
