class_name NightSkyline
extends RefCounted
# The towers round the flooded ward and the adverts hung on them: along local x, facing local z

enum Light { AMBER, CREAM, COLD, PINK, DARK }  # In the order of TOWER_LIGHTS, in ward_surface.gdshaderinc

const LIGHTS := {Light.AMBER: 0.28, Light.CREAM: 0.20, Light.COLD: 0.24, Light.PINK: 0.15, Light.DARK: 0.13}
const PICTURES := 8  # On the advert sheet
const SHAPES := [Vector2(6, 11), Vector2(10, 21), Vector2(15, 28), Vector2(8, 13), Vector2(24, 19), Vector2(13, 11), Vector2(12, 24)]
const HUGE := [Vector2(27, 52), Vector2(40, 32)]
const HUGE_EVERY := 8
const FOOT := 7.0  # Clear of the wall and the tram's track
const HEAD := 5.0
const SMALL := [Vector2(6, 11), Vector2(11, 8)]
const SECOND := 0.55  # The share with a small one under the first, where there's room
const GOLDEN := 0.618034  # Steps round the paces so that neighbours never share one
const FRONT := {"apart": 26.0, "z": -44.0, "low": 45.0, "more": 65.0, "share": 0.95}
const BACK := {"apart": 34.0, "z": -112.0, "low": 90.0, "more": 110.0, "share": 0.8}

# Each is where, how wide and high, its kind and light, and which row it's in
static func towers(r: WardRng, from: float, to: float) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for row: Dictionary in [FRONT, BACK]:
		var x := from + 14.0
		var last := -1
		while x < to:
			all.append({"x": x, "z": row.z - r.next() * 22.0, "wide": 19.0 + r.next() * 10.0, "high": row.low + r.next() * row.more,
				"kind": int(r.next() * 5.0) as WardCity.Tower, "row": row, "light": _light(r, last), "own": r.next()})
			last = all[-1].light
			x += row.apart * (0.8 + r.next() * 0.5)
	return all

# Never the one before's
static func _light(r: WardRng, last: int) -> Light:
	var lights := LIGHTS.duplicate()
	lights.erase(last)
	return _one_of(r, lights) as Light

# One of the keys, each as likely as its share
static func _one_of(r: WardRng, shares: Dictionary) -> int:
	var left := r.next() * float(shares.values().reduce(func(sum: float, share: float) -> float: return sum + share, 0.0))
	for key: int in shares:
		left -= shares[key]
		if left < 0.0:
			return key
	return shares.keys()[-1]

# What every part of a tower carries: from 1 so that nothing else in the city is taken for one
static func random_for(it: Dictionary) -> float:
	return 1.0 + (it.light + 0.05 + 0.9 * it.own) / Light.size()

# Each is where, size, picture and pace: 0 to 1, slow to quick
static func adverts(r: WardRng, on: Array[Dictionary]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var hung_to := -INF
	var row := {}
	for tower in on:
		if tower.row != row:
			row = tower.row
			hung_to = -INF
		if tower.kind == WardCity.Tower.SAUCER or r.next() > row.share:
			continue
		var i := all.size()
		var shapes := HUGE if i % HUGE_EVERY == HUGE_EVERY - 1 else SHAPES
		var size: Vector2 = shapes[int(r.next() * shapes.size())]
		size *= 0.85 + r.next() * 0.3
		if size.y > tower.high - FOOT - HEAD or tower.x - size.x / 2.0 < hung_to + 2.0:
			size = SHAPES[0]
		if tower.x - size.x / 2.0 < hung_to + 2.0:
			continue
		hung_to = tower.x + size.x / 2.0
		var low: float = FOOT + size.y / 2.0 + (tower.high * 0.45 if row == BACK else 0.0)
		var high: float = tower.high - HEAD - size.y / 2.0
		var y := lerpf(minf(low, high), high, r.next())
		_hang(all, r, tower, y, size)
		var small: Vector2 = SMALL[int(r.next() * SMALL.size())]
		var under := y - size.y / 2.0 - 3.0 - small.y / 2.0
		if r.next() < SECOND and under > FOOT + small.y / 2.0:
			_hang(all, r, tower, lerpf(FOOT + small.y / 2.0, under, r.next()), small)
	return all

static func _hang(all: Array[Dictionary], r: WardRng, tower: Dictionary, y: float, size: Vector2) -> void:
	var before: int = all[-1].picture if all.size() > 0 else 0
	all.append({"at": Vector3(tower.x, WardCity.WALL_TOP + y, tower.z + tower.wide * 0.5 + 1.2), "size": size,
		"picture": (before + 1 + int(r.next() * (PICTURES - 1))) % PICTURES, "pace": 0.05 + 0.9 * fposmod(all.size() * GOLDEN, 1.0), "tower": tower})

static func draw_tower(kit: WardKit, r: WardRng, it: Dictionary) -> void:
	kit.shared_random = random_for(it)
	WardCity._tower(kit, r, it.x, it.z, it.wide, it.high, it.kind, 12)
	kit.shared_random = -1.0

static func draw_advert(kit: WardKit, it: Dictionary) -> void:
	kit.box(it.at - Vector3(0, 0, 0.4), Vector3(it.size.x + 1.2, it.size.y + 1.2, 0.8), WardCity.PAINT, WardCity.Role.WHITE, WardCity.EXACT)
	kit.box(it.at, Vector3(it.size.x, it.size.y, 0.3), WardCity.PAINT, WardCity.Role.AD, {"exact": true, "random": (it.picture + it.pace) / PICTURES})
