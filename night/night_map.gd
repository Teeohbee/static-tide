class_name NightMap
extends RefCounted
# The flooded ward as the tug finds it: what stands in the water, in metres with home at the origin

const MAP := "res://data/night_map.json"
const DRAUGHT := 1.5
const CELL := 32.0
const FAR := 30.0
const LANTERN := Vector2(-538.5, 183.0)
const BUOY := Vector2(-1.8, 9.8)  # Where to stop to head home
const BUOY_HALF := 0.6
const BUOY_LAMP := 7.6  # Metres up
const HOME := Vector2(600, 60)  # Only ever seen
const EAST := 150.0  # As far towards it as she goes

var data: Dictionary
var bounds: PackedVector2Array
var _solids: Array[PackedVector2Array] = []
var _tall: Array[bool] = []
var _cells := {}  # Vector2i -> indices into _solids

func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	bounds = Geometry2D.intersect_polygons(shape_of(data.bounds), _box(Rect2(-5000, -5000, 5000 + EAST, 10000)))[0]
	for building: Dictionary in data.buildings:
		if building.top > -DRAUGHT:
			_add(shape_of(building.shape), building.top > 5.0)
	for kind: String in ["deck_shows", "deck_under", "jam", "slabs"]:
		for ring: Array in data[kind]:
			_add(shape_of(ring), false)
	_add(shape_of(data.temple), true)
	_add(_box(Rect2(BUOY, Vector2.ZERO).grow(BUOY_HALF)), false)
	_add(_box(Rect2(LANTERN - Vector2.ONE, Vector2.ONE * 2.0)), false)

static func shape_of(ring: Array) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for p: Array in ring:
		shape.append(point(p))
	return shape

static func point(p: Array) -> Vector2:
	return Vector2(p[0], p[1])

static func _box(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _add(shape: PackedVector2Array, tall: bool) -> void:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	box = box.grow(FAR)
	var from := Vector2i((box.position / CELL).floor())
	var to := Vector2i((box.end / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			_cells.get_or_add(Vector2i(x, y), []).append(_solids.size())
	_solids.append(shape)
	_tall.append(tall)

# Metres of open water round p, up to FAR; below zero inside something
func clearance(p: Vector2, tall_only := false) -> float:
	var room := FAR if tall_only else minf(FAR, -outside(bounds, p))
	for i: int in _cells.get(Vector2i((p / CELL).floor()), []):
		if _tall[i] or not tall_only:
			room = minf(room, outside(_solids[i], p))
	return room

func way_out(p: Vector2) -> Vector2:
	const STEP := 0.05
	var slope := Vector2(clearance(p + Vector2(STEP, 0)) - clearance(p - Vector2(STEP, 0)),
		clearance(p + Vector2(0, STEP)) - clearance(p - Vector2(0, STEP)))
	return slope.normalized()

# How far p is outside the shape; below zero within it
static func outside(shape: PackedVector2Array, p: Vector2) -> float:
	var nearest := INF
	for i in shape.size():
		var on_edge := Geometry2D.get_closest_point_to_segment(p, shape[i], shape[(i + 1) % shape.size()])
		nearest = minf(nearest, p.distance_squared_to(on_edge))
	return sqrt(nearest) * (-1.0 if Geometry2D.is_point_in_polygon(p, shape) else 1.0)
