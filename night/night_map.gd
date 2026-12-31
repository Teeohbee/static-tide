class_name NightMap
extends RefCounted
# The flooded ward as the tug finds it: what stands in the water, in metres with home at the origin

const MAP := "res://data/night_map.json"
const DRAUGHT := 1.5  # What lies deeper than this she sails over
const UNMOVED := 4.9  # Roofs this deep stay where they are. The ones above are pressed down out of her keel's way
const KEEL := Vector2(1.6, 1.5)  # How deep it comes in flat water, and how much deeper in the troughs of an open storm
const FREEBOARD := 0.7  # Everything else stands at least this high, clear of the swell
const FOOTPRINTS := {"hut": Vector2(3.0, 2.6), "tank": Vector2(2.0, 2.0), "mast": Vector2(0.4, 0.4), "pole": Vector2(0.4, 0.4), "machine": WaitingRoof.SIZE, "flood_mast": Vector2.ONE * FloodMast.WIDE,
	"temple": TempleTop.SOLID, "gate": TempleTop.GATE_SIZE, "sign": DrownedStreet.SIGN_SIZE}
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
var stands: Array[Dictionary] = []  # What still shows over the sunken roofs: kind, at, turn, the roof it's on and how far a pole leans
var _solids: Array[PackedVector2Array] = []
var _tall: Array[bool] = []
var _cells := {}  # Vector2i -> indices into _solids

func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	bounds = Geometry2D.intersect_polygons(shape_of(data.bounds), _box(Rect2(-5000, -5000, 5000 + EAST, 10000)))[0]
	for building: Dictionary in data.buildings:
		var shape := shape_of(building.shape)
		if building.top > 0.0:
			building.top = maxf(building.top, FREEBOARD)
			_add(shape, building.top > 5.0)
			continue
		var is_shoal: bool = building.top > -DRAUGHT
		if building.top > -UNMOVED:
			building.top = remap(minf(building.top, -DRAUGHT), -DRAUGHT, -UNMOVED, -clear_of_her(shape), -UNMOVED)
		if is_shoal:
			_leave_standing(shape, building.kind == "wash", building.top)
	for kind: String in ["deck_shows", "deck_under", "jam", "slabs"]:
		for ring: Array in data[kind]:
			_add(shape_of(ring), false)
	_add(footprint("temple", NightLandmarks.TEMPLE, TempleTop.TURN), true)
	_add(footprint("gate", TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE), TempleTop.TURN), true)
	_add(footprint("sign", DrownedStreet.on_the_map(DrownedStreet.SIGN.x, DrownedStreet.SIGN.y), DrownedStreet.TURN), true)
	_add(_box(Rect2(BUOY, Vector2.ZERO).grow(BUOY_HALF)), false)
	_add(footprint("flood_mast", LANTERN, 0.0), false)
	_add(footprint("machine", NightLandmarks.MACHINE, NightLandmarks.MACHINE_TURN), false)

# How deep a sunken roof has to lie for her to pass over it in a storm
static func clear_of_her(shape: PackedVector2Array) -> float:
	var open_sea := NightSea.shelter(middle(shape), 1.0)
	for p in shape:
		open_sea = maxf(open_sea, NightSea.shelter(p, 1.0))
	return KEEL.x + KEEL.y * open_sea

# Whatever a sunken roof had on it that's tall enough to show
func _leave_standing(shape: PackedVector2Array, is_wash: bool, roof: float) -> void:
	var at := middle(shape)
	if not Geometry2D.is_point_in_polygon(at, shape) or at.distance_to(NightLandmarks.MACHINE) < 6.0:
		return
	var rng := WardRng.new(int(absf(at.x * 7.0 + at.y)))
	var turn := rng.next() * TAU
	var kind := rng.next()
	if is_wash:
		if kind < 0.6:
			_add(_stand("pole", at, turn, roof, rng.next() * 2.4), false)
		return
	var ground := PackedVector2Array()  # One solid, or her bow wedges between the two
	if kind < 0.7:
		ground.append_array(_stand("hut" if kind < 0.4 else "tank", at, turn, roof))
	if kind > 0.55 or kind < 0.15:
		ground.append_array(_stand("mast", at + Vector2(1.8, 0.8).rotated(-turn), turn, roof))
	_add(Geometry2D.convex_hull(ground).slice(1), false)

func _stand(kind: String, at: Vector2, turn: float, roof: float, lean := 0.0) -> PackedVector2Array:
	stands.append({"kind": kind, "at": at, "turn": turn, "roof": roof, "lean": lean})
	return footprint(kind, at, turn)

# The ground a thing covers, turned the way the kit turns it
static func footprint(kind: String, at: Vector2, turn: float) -> PackedVector2Array:
	var size: Vector2 = FOOTPRINTS[kind]
	if kind == "tank":
		return Transform2D(-turn, at) * _round(size.x / 2.0)
	return Transform2D(-turn, at) * _box(Rect2(-size / 2.0, size))

static func middle(shape: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in shape:
		sum += p
	return sum / shape.size()

static func shape_of(ring: Array) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for p: Array in ring:
		shape.append(point(p))
	return shape

static func point(p: Array) -> Vector2:
	return Vector2(p[0], p[1])

static func _round(radius: float) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 12:
		shape.append(Vector2.from_angle(TAU * i / 12.0) * radius)
	return shape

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
