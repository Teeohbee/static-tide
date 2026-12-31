class_name SunkenCity
extends RefCounted
# The seabed under the tug and what is left on the sunken roofs, in cells small enough to draw only near her

const Role := WardPalette.Role
const EXACT := {"exact": true}
const CELL := 50.0
const SEABED := DrownedStreet.ROAD - 0.3
const SPARE := 0.02  # Metres a thing may stand over the depth that's clear of her
const LAYER := 1 << 2  # Out of the mirror's sight
const SEEN_WITHIN := 120.0  # Metres from the camera to a cell's middle: past that the murk hides all of it
const REGION := Rect2(-1000, -250, 1250, 750)
const TRIES := 9
const LAMPS := "res://data/street_lamps.json"
const LAMP_HIGH := 9.5
const SNAPPED := 0.18  # Share of the street lamps
const LEANING := 0.45
const POST := "949078"
const DEAD_HEAD := "908a70"  # Its level top catches the most light, and mustn't look switched on
const FALLEN_IN := 0.7  # Share of the roofs with room for it
const THE_STREET := DrownedStreet.MURK.y + 4.0  # Metres round its middle where nothing has fallen or grown
const PIT := 2.8
const BROKEN_NEAR_THE_TOP := 0.35  # Where the pieces would show between the streaks on the water
const BROKEN := 0.75  # Share of the lengths of parapet with a gap in them
const FELL_INWARDS := 0.35  # Share of the gaps with what fell from them lying below
const CURRENT := Vector2(-0.8, 0.45)
const KELP := ["5a6440", "5a5a3c", "4c5e44", "5e583a"]
const WEED := ["3e4c34", "4a5238"]
const PLANT := ["3d4a45", "44473a", "50352a", "42504f", "57533f", "54402f"]

# What there is to draw in each cell: calls that take a kit
static func cells(map: NightMap) -> Dictionary:
	var found := {}
	for building: Dictionary in map.data.buildings:
		if building.top < 0.0 and building.top > NightKit.SEEN_DOWN_TO:
			var shape := NightMap.shape_of(building.shape)
			var top: float = building.top
			found.get_or_add(_cell_at(NightMap.middle(shape)), []).append(func(kit: WardKit) -> void: roof(kit, shape, top))
	for lamp: Array in JSON.parse_string(FileAccess.get_file_as_string(LAMPS)):
		var at := NightMap.point(lamp)
		var turn := -float(lamp[2])
		found.get_or_add(_cell_at(at), []).append(func(kit: WardKit) -> void: street_lamp(kit, at, turn))
	return found

static func _cell_at(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor())

static func middle_of(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2.ONE * 0.5) * CELL

static func poured(draws: Array) -> WardKit:
	var kit := WardKit.new()
	kit.add_on(func() -> void:
		for draw: Callable in draws:
			draw.call(kit))
	return kit

static func mesh_of(draws: Array) -> ArrayMesh:
	return poured(draws).mesh_of("loose")

# Drawn only where she can see them, and never in the mirror
static func piece_of(mesh: ArrayMesh, surface: Material, seen_within := SEEN_WITHIN) -> WardPiece:
	var piece := WardPiece.new()
	piece.mesh = mesh
	piece.material_override = surface
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.extra_cull_margin = 1.0
	piece.visibility_range_end = seen_within
	piece.layers = LAYER
	return piece

static func seabed(kit: WardKit) -> void:
	kit.start("hull2", Role.WALL)
	var corners: Array[int] = []
	for corner: Vector2 in [REGION.position, Vector2(REGION.end.x, REGION.position.y), REGION.end, Vector2(REGION.position.x, REGION.end.y)]:
		corners.append(kit.vertex(Vector3(corner.x, SEABED, corner.y), Vector3.UP, corner.x, corner.y))
	kit.quad(corners[0], corners[1], corners[2], corners[3])

static func roof(kit: WardKit, shape: PackedVector2Array, top: float) -> void:
	var at := NightMap.middle(shape)
	var r := WardRng.new(int(absf(at.x * 13.0 + at.y * 5.0)))
	var decay := WardRng.new(int(absf(at.x * 17.0 + at.y * 3.0)))
	var room := SPARE - NightMap.clear_of_her(shape) - top
	var hole := fallen_in(shape, top)
	var is_ruin := not _by_the_street(shape)
	_parapet(kit, shape, top, minf(0.7, room), decay, is_ruin)
	if not hole.is_empty():
		_pit(kit, hole, top, decay)
	if room > 0.25:
		_clutter(kit, shape, top, room, r, hole)
	if room > 0.5 and is_ruin:
		_kelp_beds(kit, shape, top, room, decay, hole)

static func _parapet(kit: WardKit, shape: PackedVector2Array, top: float, high: float, r: WardRng, is_ruin: bool) -> void:
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var long := a.distance_to(b)
		var gap := 0.0 if not is_ruin or r.next() > (BROKEN if high > 0.65 else BROKEN_NEAR_THE_TOP) or long < 5.0 else minf(2.5 + r.next() * 5.0, long * 0.6)
		var from := (long - gap) * (0.15 + r.next() * 0.7)
		var along := (b - a) / maxf(long, 0.01)
		if gap > 0.0:
			_curb(kit, shape, a, a + along * from, top, high)
			_curb(kit, shape, a + along * (from + gap), b, top, high)
			if r.next() < FELL_INWARDS:
				_rubble(kit, shape, a + along * (from + gap * 0.5), top, high, r)
		else:
			_curb(kit, shape, a, b, top, high)
		if is_ruin:
			_weed(kit, shape, a, b, top, high, r)

# What fell inwards from a gap in the parapet, in a heap at the foot of it
static func _rubble(kit: WardKit, shape: PackedVector2Array, gap: Vector2, top: float, high: float, r: WardRng) -> void:
	if high < 0.3:
		return
	var heap := gap.move_toward(NightMap.middle(shape), 1.2)
	for i in 4:
		var at := heap + Vector2.from_angle(r.next() * TAU) * 0.55 * minf(i, 1.0)
		var size := 1.3 - i * 0.28
		if -NightMap.outside(shape, at) < size * 0.7:
			continue
		kit.push(at.x, top - 0.12, at.y, r.next() * TAU, 0.0, 0.2 * r.next())
		_crate(kit, Vector3.ZERO, Vector3(size, high * 0.5 * size, size * 0.6), "cloth1", Role.WALL)
		kit.pop()

# Weed hanging down the wall from the roof's edge, in clumps
static func _weed(kit: WardKit, shape: PackedVector2Array, a: Vector2, b: Vector2, top: float, high: float, r: WardRng) -> void:
	var out := (b - a).normalized().orthogonal()
	if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.05, shape):
		out = -out
	var long := a.distance_to(b)
	for clump in floori(long / 6.0):
		var middle := long * r.next()
		var paint: String = r.pick(WEED)
		if r.next() < 0.45:
			continue
		for i in 4:
			var along := clampf(middle + (i - 1.5) * 0.55, 0.9, long - 0.9)
			var foot := a + (b - a) / long * along + out * 0.12
			kit.push(foot.x, top + high * 0.5, foot.y, atan2(out.x, out.y))
			_frond(kit, Vector3((r.next() - 0.5) * 0.6, -0.5 - r.next() * r.next() * 3.4, 0.1), 0.3 + r.next() * 0.3, 0.5, paint, Vector3.BACK)
			kit.pop()

# Each clump springs from one spot and leans the way the current runs: a few long fronds among many short ones
static func _kelp_beds(kit: WardKit, shape: PackedVector2Array, top: float, room: float, r: WardRng, hole: PackedVector2Array) -> void:
	var around := _around(shape)
	for bed in 2 + int(r.next() * 4.0):
		var at := around.position + around.size * Vector2(r.next(), r.next())
		var paint: String = r.pick(KELP)
		var tall := minf(room - 0.15, 1.2 + r.next() * 4.0)
		var count := 4 + int(r.next() * 9.0)
		for i in count:
			var from_root := Vector2.from_angle(r.next() * TAU) * r.next()
			var foot := at + from_root * 0.8
			var up := tall * lerpf(0.2, 1.0, pow(r.next(), 1.8))
			var wide := 0.2 + r.next() * 0.35
			var turn := r.next() * TAU
			var lean := (from_root * 0.5 + CURRENT * (0.4 + 0.4 * r.next())) * minf(up, 2.4)
			if NightMap.outside(shape, foot) > -1.1 or NightMap.outside(shape, foot + lean) > -0.2 or (not hole.is_empty() and NightMap.outside(hole, foot) < 1.5):
				continue
			kit.push(foot.x, top, foot.y, turn)
			lean = lean.rotated(turn)
			_frond(kit, Vector3(lean.x, up, lean.y), wide, 1.0, paint)
			kit.pop()

# A ribbon from here to `tip`, narrowing, that sways more the further along it is. It takes the light as the roof under it does
static func _frond(kit: WardKit, tip: Vector3, wide: float, sway: float, paint: String, facing := Vector3(0, 0.8, 0.6)) -> void:
	const PARTS := 4
	kit.start(paint, Role.LEAF)
	var before := Vector2i.ZERO
	for i in PARTS + 1:
		var t := float(i) / PARTS
		var at := Vector3(tip.x * t * t, tip.y * t, tip.z * t * t)
		var half := Vector3(wide * 0.5 * (0.45 + 1.1 * t - 1.45 * t * t), 0, 0)
		var pair := Vector2i(kit.vertex(at - half, facing, 0, at.y, 1, 1, sway * t), kit.vertex(at + half, facing, 1, at.y, 1, 1, sway * t))
		if i > 0:
			kit.quad(before.x, before.y, pair.y, pair.x)
		before = pair

static func _by_the_street(shape: PackedVector2Array) -> bool:
	return NightMap.outside(shape, DrownedStreet.MIDDLE) < THE_STREET

# Where a sunken roof has fallen in, as a ragged ring, or nothing
static func fallen_in(shape: PackedVector2Array, top: float) -> PackedVector2Array:
	var middle := NightMap.middle(shape)
	var r := WardRng.new(int(absf(middle.x * 5.0 + middle.y * 19.0)))
	var ring := PackedVector2Array()
	if r.next() > FALLEN_IN or _by_the_street(shape):
		return ring
	var around := _around(shape)
	for i in TRIES:
		var at := around.position + around.size * Vector2(r.next(), r.next())
		var wide := 2.6 + r.next() * 2.4
		if -NightMap.outside(shape, at) < wide + 0.8 or (top >= -NightMap.clear_of_her(shape) - 0.001 and at.distance_to(middle) < wide + 3.0):
			continue
		for corner in 9:
			ring.append(at + Vector2.from_angle((corner + r.next() * 0.5) / 9.0 * TAU) * wide * (0.65 + 0.35 * r.next()))
		break
	return ring

# The shape in pieces that leave the hole open: cut in two through the hole, so that neither half has a hole of its own
static func with_hole(shape: PackedVector2Array, hole: PackedVector2Array) -> Array[PackedVector2Array]:
	if hole.is_empty():
		return [shape]
	const FAR := 500.0
	var at := NightMap.middle(hole)
	var pieces: Array[PackedVector2Array] = []
	for side: Rect2 in [Rect2(at.x - FAR, at.y - FAR, FAR, FAR * 2.0), Rect2(at.x, at.y - FAR, FAR, FAR * 2.0)]:
		var half := PackedVector2Array([side.position, Vector2(side.end.x, side.position.y), side.end, Vector2(side.position.x, side.end.y)])
		for part in Geometry2D.intersect_polygons(shape, half):
			pieces.append_array(Geometry2D.clip_polygons(part, hole))
	return pieces

# The room under a fallen roof: its walls, its floor, and the slab and rafters still hanging in
static func _pit(kit: WardKit, hole: PackedVector2Array, top: float, r: WardRng) -> void:
	kit.start("wallB", Role.WALL)
	for i in hole.size():
		var a := Vector3(hole[i].x, top, hole[i].y)
		var b := Vector3(hole[(i + 1) % hole.size()].x, top, hole[(i + 1) % hole.size()].y)
		var down := Vector3(0, -PIT, 0)
		var out := (b - a).cross(Vector3.UP).normalized()
		var long := a.distance_to(b)
		kit.quad(kit.vertex(a + down, out, 0, 0, long, PIT), kit.vertex(b + down, out, long, 0, long, PIT),
			kit.vertex(b, out, long, PIT, long, PIT), kit.vertex(a, out, 0, PIT, long, PIT))
	kit.start("deep", Role.TANK)
	var floor_corners := []
	for p in hole:
		floor_corners.append(kit.vertex(Vector3(p.x, top - PIT, p.y), Vector3.UP, p.x, p.y))
	var corners := Geometry2D.triangulate_polygon(hole)
	for i in range(0, corners.size(), 3):
		kit.triangle(floor_corners[corners[i]], floor_corners[corners[i + 1]], floor_corners[corners[i + 2]])
	var middle := NightMap.middle(hole)
	var edge := hole[0]
	var wide := middle.distance_to(edge)
	kit.push(edge.x, top, edge.y, -(middle - edge).angle(), 0.0, -0.75)
	_crate(kit, Vector3(wide * 0.5, -0.3, 0), Vector3(wide, 0.25, wide * 0.9), "cloth1", Role.WALL)
	kit.pop()
	for i: int in [2, 3, 5, 7]:
		var from := hole[i]
		var to := from.lerp(hole[(i + 4) % hole.size()], 0.6 + 0.4 * r.next())
		kit.tube(Vector3(from.x, top - 0.2, from.y), Vector3(to.x, top - 0.3 - r.next() * 1.2, to.y), 0.12, 0.09, "rust", Role.TANK, {"sides": 4, "exact": true, "open": true})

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

static func _clutter(kit: WardKit, shape: PackedVector2Array, top: float, room: float, r: WardRng, hole: PackedVector2Array) -> void:
	var turn := _along(shape)
	var around := _around(shape)
	var taken: Array[Vector3] = []
	if not hole.is_empty():
		var middle := NightMap.middle(hole)
		taken.append(Vector3(middle.x, middle.y, 5.0))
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

static func _around(shape: PackedVector2Array) -> Rect2:
	var around := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		around = around.expand(p)
	return around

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
		kit.push(i * 1.3 - 0.7, -0.2 * i, 0.3 * i, 0.5 * i, 0.0, -0.3 * i)
		_crate(kit, Vector3.ZERO, Vector3(1.0, 0.9, 1.1), r.pick(PLANT), Role.TANK)
		kit.pop()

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
	_post(kit, from, LAMP_HIGH, 0.2)
	var bend := Vector3(0.6, LAMP_HIGH + 0.45, 0)
	kit.tube(Vector3(0, LAMP_HIGH - 0.1, 0), bend, 0.13, 0.1, POST, Role.TANK, {"sides": 4, "exact": true, "open": true})
	kit.tube(bend, Vector3(1.7, LAMP_HIGH + 0.4, 0), 0.1, 0.08, POST, Role.TANK, {"sides": 4, "exact": true, "open": true})
	_crate(kit, Vector3(2.2, LAMP_HIGH + 0.16, 0), Vector3(1.3, 0.34, 1.0), DEAD_HEAD, Role.TANK)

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
