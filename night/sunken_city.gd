class_name SunkenCity
extends RefCounted
# The seabed under the tug and what is left on the sunken roofs, in cells small enough to draw only near her

const Role := WardPalette.Role
const EXACT := {"exact": true}
const CELL := 50.0
const SEABED := DrownedStreet.ROAD - 0.3
const CLEAR_OF_HER := -1.48  # Nothing here reaches higher: her keel comes this near in the trough of a light swell
const LAYER := 1 << 2  # Out of the mirror's sight
const SEEN_WITHIN := 120.0  # Metres from the camera to a cell's middle: past that the murk hides all of it
const REGION := Rect2(-1000, -250, 1250, 750)
const TRIES := 9
const LAMPS := "res://data/street_lamps.json"
const LAMP_HIGH := 9.5
const SNAPPED := 0.18  # Share of the street lamps
const LEANING := 0.45
const POST := "a8a288"
const DEAD_HEAD := "908a70"  # Its level top catches the most light, and mustn't look switched on
const PLANT := ["3d4a45", "44473a", "50352a", "42504f", "57533f", "54402f"]

static func draw(kit: NightKit) -> void:
	kit.add_on(func() -> void:
		_seabed(kit)
		for building: Dictionary in kit.map.data.buildings:
			if building.top < 0.0 and building.top > NightKit.SEEN_DOWN_TO:
				var shape := NightMap.shape_of(building.shape)
				_in_cell(kit, NightMap.middle(shape), roof.bind(kit, shape, building.top))
		for lamp: Array in JSON.parse_string(FileAccess.get_file_as_string(LAMPS)):
			_in_cell(kit, NightMap.point(lamp), street_lamp.bind(kit, NightMap.point(lamp), -float(lamp[2]))))

# Keeps what is down here from being drawn where it can't be seen
static func settle(piece: MeshInstance3D) -> void:
	if piece.name.begins_with("under"):
		piece.visibility_range_end = SEEN_WITHIN
	elif piece.name != "seabed":
		return
	piece.layers = LAYER

static func _in_cell(kit: NightKit, at: Vector2, draw_it: Callable) -> void:
	kit.begin_part("under_%d_%d" % [floori(at.x / CELL), floori(at.y / CELL)])
	draw_it.call()
	kit.end_part()

static func _seabed(kit: NightKit) -> void:
	kit.begin_part("seabed")
	kit.start("hull2", Role.WALL)
	var corners: Array[int] = []
	for corner: Vector2 in [REGION.position, Vector2(REGION.end.x, REGION.position.y), REGION.end, Vector2(REGION.position.x, REGION.end.y)]:
		corners.append(kit.vertex(Vector3(corner.x, SEABED, corner.y), Vector3.UP, corner.x, corner.y))
	kit.quad(corners[0], corners[1], corners[2], corners[3])
	kit.end_part()

static func roof(kit: WardKit, shape: PackedVector2Array, top: float) -> void:
	var at := NightMap.middle(shape)
	var r := WardRng.new(int(absf(at.x * 13.0 + at.y * 5.0)))
	var room := CLEAR_OF_HER - top
	_parapet(kit, shape, top, minf(0.7, room))
	if room > 0.25:
		_clutter(kit, shape, top, room, r)

static func _parapet(kit: WardKit, shape: PackedVector2Array, top: float, high: float) -> void:
	for i in shape.size():
		_curb(kit, shape, shape[i], shape[(i + 1) % shape.size()], top, high)

# A length of wall along the roof's edge, thick inwards
static func _curb(kit: WardKit, shape: PackedVector2Array, a: Vector2, b: Vector2, top: float, high: float) -> void:
	const THICK := 0.35
	if a.distance_to(b) < 0.5:
		return
	var inwards := (b - a).normalized().orthogonal()
	if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + inwards * 0.05, shape):
		inwards = -inwards
	var long := a.distance_to(b)
	var on := (a + b) * 0.5 + inwards * THICK * 0.5
	kit.push(on.x, top, on.y, -(b - a).angle())
	_crate(kit, Vector3.ZERO, Vector3(long - THICK, high, THICK), "cloth1", Role.WALL)
	kit.pop()

static func _clutter(kit: WardKit, shape: PackedVector2Array, top: float, room: float, r: WardRng) -> void:
	var turn := _along(shape)
	var around := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		around = around.expand(p)
	var taken: Array[Vector3] = []
	for i in TRIES:
		var at := around.position + around.size * Vector2(r.next(), r.next())
		var kind := r.next()
		var size := 2.0 if kind < 0.3 else 1.5 if kind < 0.7 else 1.1
		if -NightMap.outside(shape, at) < size + 0.4 or taken.any(func(it: Vector3) -> bool: return Vector2(it.x, it.y).distance_to(at) < it.z + size):
			continue
		taken.append(Vector3(at.x, at.y, size))
		kit.push(at.x, top, at.y, turn)
		if kind < 0.3 and room > 2.4:
			_stair_head(kit)
		elif kind < 0.5 and room > 1.0:
			_air_plant(kit, r)
		elif kind > 0.8 and room > 1.8:
			kit.tube(Vector3.ZERO, Vector3(0, 1.7, 0), 0.75, 0.75, r.pick(["deep", "tank"]), Role.TANK, {"sides": 7, "exact": true})
		elif kind < 0.65:
			_skylight(kit)
		else:
			_crate(kit, Vector3.ZERO, Vector3(1.6, minf(0.5, room), 1.2), r.pick(PLANT), Role.TANK)
		kit.pop()

# The way its longest side runs, as a turn about y
static func _along(shape: PackedVector2Array) -> float:
	var longest := Vector2.ZERO
	for i in shape.size():
		var side := shape[(i + 1) % shape.size()] - shape[i]
		if side.length() > longest.length():
			longest = side
	return -longest.angle()

static func _stair_head(kit: WardKit) -> void:
	_crate(kit, Vector3.ZERO, Vector3(2.4, 2.3, 2.6), "wallB", Role.WALL)
	_crate(kit, Vector3(0, 0, 1.33), Vector3(0.9, 1.9, 0.06), "nboard", Role.TANK)

static func _air_plant(kit: WardKit, r: WardRng) -> void:
	for i in 2:
		_crate(kit, Vector3(i * 1.4 - 0.7, 0, 0), Vector3(1.0, 0.9, 1.1), r.pick(PLANT), Role.TANK)

static func _skylight(kit: WardKit) -> void:
	_crate(kit, Vector3.ZERO, Vector3(2.4, 0.2, 1.5), "frame", Role.WALL)
	_crate(kit, Vector3(0, 0.2, 0), Vector3(2.1, 0.02, 1.2), "nboard", Role.TANK)

# Its arm reaches along local x, over the road
static func street_lamp(kit: WardKit, at: Vector2, turn: float) -> void:
	var r := WardRng.new(int(absf(at.x * 11.0 + at.y * 3.0)))
	var fate := r.next()
	kit.push(at.x, SEABED, at.y, turn)
	if fate < SNAPPED:
		var stump := 1.0 + r.next() * 2.0
		_post(kit, 0.0, stump, 0.24)
		kit.push(0.4, 0.3, 0.0, r.next() * 1.6 - 0.8, 0.0, -PI / 2.0 + 0.06)
		_lamp_top(kit, stump)
		kit.pop()
	else:
		var lean := 0.0 if fate > SNAPPED + LEANING else 0.14 + r.next() * 0.26
		kit.push(0, 0, 0, 0, (r.next() - 0.5) * lean, -lean if r.next() < 0.7 else lean)
		_lamp_top(kit, 0.0)
		kit.pop()
	kit.pop()

static func _lamp_top(kit: WardKit, from: float) -> void:
	_post(kit, from, LAMP_HIGH, 0.27)
	kit.tube(Vector3(0, LAMP_HIGH - 0.15, 0), Vector3(1.8, LAMP_HIGH + 0.25, 0), 0.17, 0.13, POST, Role.TANK, {"sides": 4, "exact": true, "open": true})
	_crate(kit, Vector3(2.2, LAMP_HIGH + 0.06, 0), Vector3(1.5, 0.32, 0.8), DEAD_HEAD, Role.TANK)

static func _post(kit: WardKit, from: float, to: float, wide: float) -> void:
	kit.tube(Vector3(0, from, 0), Vector3(0, to, 0), wide, wide * 0.7, POST, Role.TANK, {"sides": 4, "exact": true, "open": true})

# A box standing on `foot`, without the underside nobody sees
static func _crate(kit: WardKit, foot: Vector3, size: Vector3, paint: String, role: int) -> void:
	kit.start(paint, role)
	var x := size.x * 0.5
	var z := size.z * 0.5
	var y := size.y
	for side: Array in [[Vector3.UP, Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z)],
			[Vector3.BACK, Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, y, z), Vector3(-x, y, z)],
			[Vector3.FORWARD, Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, y, -z), Vector3(-x, y, -z)],
			[Vector3.RIGHT, Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(x, y, z), Vector3(x, y, -z)],
			[Vector3.LEFT, Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(-x, y, z), Vector3(-x, y, -z)]]:
		var wide := (side[1] as Vector3).distance_to(side[2])
		var tall := (side[2] as Vector3).distance_to(side[3])
		kit.quad(kit.vertex(foot + side[1], side[0], 0, 0, wide, tall), kit.vertex(foot + side[2], side[0], wide, 0, wide, tall),
			kit.vertex(foot + side[3], side[0], wide, tall, wide, tall), kit.vertex(foot + side[4], side[0], 0, tall, wide, tall))
