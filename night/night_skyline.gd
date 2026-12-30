class_name NightSkyline
extends RefCounted
# The towers round the flooded ward and the adverts hung on them: along local x, facing local z

enum Shape { STEPPED, ROUND, TWIN, SAUCER, TWISTED, BLOCK }  # The first five are WardCity.Tower's
enum Light { AMBER, CREAM, COLD, PINK, DARK }  # In the order of TOWER_LIGHTS, in ward_surface.gdshaderinc
enum Size { LOW, MIDDLE, THIN, GIANT }

const SIZES := {
	Size.LOW: {"wide": Vector2(35, 55), "high": Vector2(20, 40), "shapes": [Shape.BLOCK]},
	Size.MIDDLE: {"wide": Vector2(19, 27), "high": Vector2(55, 85), "shapes": [Shape.STEPPED, Shape.ROUND, Shape.TWIN, Shape.SAUCER, Shape.TWISTED, Shape.BLOCK]},
	Size.THIN: {"wide": Vector2(8, 12), "high": Vector2(85, 125), "shapes": [Shape.ROUND, Shape.BLOCK, Shape.STEPPED]},
	Size.GIANT: {"wide": Vector2(32, 40), "high": Vector2(190, 225), "shapes": [Shape.STEPPED, Shape.ROUND, Shape.TWISTED]},
}
const LIGHTS := {Light.AMBER: 0.28, Light.CREAM: 0.20, Light.COLD: 0.24, Light.PINK: 0.15, Light.DARK: 0.13}
const FRONT := {"z": -44.0, "taller": 0.0, "share": 0.95, "sizes": {Size.LOW: 0.34, Size.MIDDLE: 0.42, Size.THIN: 0.24}}
const BACK := {"z": -112.0, "taller": 30.0, "share": 0.8, "sizes": {Size.MIDDLE: 0.55, Size.THIN: 0.33, Size.GIANT: 0.25}}
const BETWEEN := Vector2(2.0, 14.0)
const GAPS_EVERY := Vector2(130.0, 240.0)
const GAPS := Vector2(30.0, 60.0)
const GIANTS_APART := 300.0
const DEEPEST := 22.0

const PICTURES := 8  # On the advert sheet
const SHAPES := [Vector2(6, 11), Vector2(10, 21), Vector2(15, 28), Vector2(8, 13), Vector2(24, 19), Vector2(13, 11), Vector2(12, 24)]
const HUGE := [Vector2(27, 52), Vector2(40, 32)]
const HUGE_EVERY := 8
const FRAME := 0.6
const FOOT := 7.0  # Clear of the wall and the tram's track
const HEAD := 5.0
const HUNG_UP_TO := 130.0  # Higher ones would be cut off by the top of the screen
const SMALL := [Vector2(6, 11), Vector2(11, 8)]
const SECOND := 0.55  # The share with a small one under the first, where there's room
const GOLDEN := 0.618034  # Steps round the paces so that neighbours never share one

# --- Towers ---

# Each is where, how wide and high, its size, shape and light, and which row it's in
static func towers(r: WardRng, from: float, to: float) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var gaps := _gaps(r, from, to)
	for row: Dictionary in [FRONT, BACK]:
		var x := from
		var last := {"shape": -1, "light": -1}
		var giant := {"shape": -1, "light": -1, "x": from - GIANTS_APART * 0.5}
		while true:
			var it := _tower(r, row, last, giant, x - giant.x > GIANTS_APART)
			x += it.wide / 2.0
			for gap in gaps:
				if x + it.wide / 2.0 > gap.x and x - it.wide / 2.0 < gap.y:
					x = gap.y + it.wide / 2.0
			if x + it.wide / 2.0 > to:
				break
			it.x = x
			all.append(it)
			last = it
			if it.size == Size.GIANT:
				giant = it
			x += it.wide / 2.0 + lerpf(BETWEEN.x, BETWEEN.y, r.next())
	return all

# Stretches of open sky, the same in both rows
static func _gaps(r: WardRng, from: float, to: float) -> Array[Vector2]:
	var all: Array[Vector2] = []
	var x := from
	while true:
		x += lerpf(GAPS_EVERY.x, GAPS_EVERY.y, r.next())
		var wide := lerpf(GAPS.x, GAPS.y, r.next())
		if x + wide > to:
			return all
		all.append(Vector2(x, x + wide))
		x += wide
	return all

# Never the shape or the light of the one before, nor a giant those of the last giant
static func _tower(r: WardRng, row: Dictionary, last: Dictionary, giant: Dictionary, may_be_giant: bool) -> Dictionary:
	var sizes: Dictionary = row.sizes.duplicate()
	for size: Size in row.sizes:
		if size == Size.GIANT and not may_be_giant or SIZES[size].shapes == [last.shape]:
			sizes.erase(size)
	var size: Size = _one_of(r, sizes)
	var lights := LIGHTS.duplicate()
	lights.erase(last.light)
	var used := [last.shape]
	if size == Size.GIANT:
		lights.erase(giant.light)
		used.append(giant.shape)
	var kind: Dictionary = SIZES[size]
	return {"row": row, "size": size, "light": _one_of(r, lights), "own": r.next(), "z": row.z - r.next() * 22.0,
		"shape": r.pick(kind.shapes.filter(func(shape: Shape) -> bool: return not shape in used)),
		"wide": lerpf(kind.wide.x, kind.wide.y, r.next()), "high": lerpf(kind.high.x, kind.high.y, r.next()) + row.taller}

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

# How wide its wall is this far up, and how far in front of its middle
static func wall(it: Dictionary, up: float) -> Vector2:
	var share: float = up / it.high
	match it.shape:
		Shape.STEPPED:
			var wide: float = it.wide * pow(0.78, 0 if share < 0.38 else 1 if share < 0.65 else 2 if share < 0.85 else 3)
			return Vector2(wide, wide * 0.4)
		Shape.ROUND:
			var radius: float = it.wide * lerpf(0.5, 0.4, share)
			return Vector2(radius * 1.8, radius)
		Shape.TWIN:
			return Vector2(it.wide if share < 0.86 else 0.0, it.wide * 0.275 + 1.0)
		Shape.TWISTED:
			var slice := floorf(share * 12.0)
			var wide: float = it.wide * (1.0 - slice * 0.028)
			var turn := absf(-0.5 + slice * 0.085)
			return Vector2(wide, wide * 0.5 * (cos(turn) + sin(turn)))
		Shape.BLOCK:
			return Vector2(it.wide, _deep(it) / 2.0)
	return Vector2.ZERO

static func _deep(it: Dictionary) -> float:
	return minf(it.wide * 0.8, DEEPEST)

static func draw_tower(kit: WardKit, r: WardRng, it: Dictionary) -> void:
	kit.shared_random = random_for(it)
	if it.shape == Shape.BLOCK:
		_block(kit, r, it)
	else:
		WardCity._tower(kit, r, it.x, it.z, it.wide, it.high, it.shape, 12)
	kit.shared_random = -1.0

static func _block(kit: WardKit, r: WardRng, it: Dictionary) -> void:
	var foot := Vector3(it.x, WardCity.WALL_TOP, it.z)
	var deep := _deep(it)
	var paint := "city" if r.next() < 0.5 else "city2"
	kit.box(foot + Vector3(0, it.high / 2.0, 0), Vector3(it.wide, it.high, deep), paint, WardCity.Role.CITY, WardCity.EXACT)
	kit.box(foot + Vector3(0, it.high, 0), Vector3(it.wide + 0.7, 0.6, deep + 0.7), "cstrip", WardCity.Role.STRIP, WardCity.EXACT)
	kit.box(foot + Vector3((r.next() - 0.5) * it.wide * 0.5, it.high + 2.0, 0), Vector3(it.wide * 0.3, 4.0, deep * 0.5), WardCity.PAINT, WardCity.Role.WHITE, WardCity.EXACT)

# --- Adverts ---

# Each is where, size, picture and pace: 0 to 1, slow to quick
static func adverts(r: WardRng, on: Array[Dictionary]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var since_huge := 0
	for tower in on:
		if r.next() > tower.row.share:
			continue
		var low: float = FOOT + (tower.high * 0.45 if tower.row == BACK else 0.0)
		var scale := 0.85 + r.next() * 0.3
		var fits := func(size: Vector2) -> bool: return _fits(tower, low, size * scale)
		var huge := HUGE.filter(fits)
		var usual := SHAPES.filter(fits)
		if usual.is_empty():
			continue
		var is_huge := since_huge >= HUGE_EVERY - 1 and not huge.is_empty()
		since_huge = 0 if is_huge else since_huge + 1
		var size: Vector2 = r.pick(huge if is_huge else usual) * scale
		var y := low + size.y / 2.0
		var room := maxf(minf(tower.high - HEAD, HUNG_UP_TO) - low - size.y, 0.0)
		var up := r.next()
		while not _fits(tower, low + room * up, size):
			up *= 0.5
		y += room * up
		_hang(all, r, tower, y, size)
		var small: Vector2 = SMALL[int(r.next() * SMALL.size())]
		var under := y - size.y / 2.0 - 3.0 - small.y / 2.0
		if r.next() < SECOND and under > FOOT + small.y / 2.0 and _fits(tower, under - small.y / 2.0, small):
			_hang(all, r, tower, lerpf(FOOT + small.y / 2.0, under, r.next()), small)
	return all

static func _fits(tower: Dictionary, bottom: float, size: Vector2) -> bool:
	return bottom + size.y < tower.high - HEAD + 0.01 and size.x + FRAME * 2.0 < wall(tower, bottom + size.y).x

static func _hang(all: Array[Dictionary], r: WardRng, tower: Dictionary, y: float, size: Vector2) -> void:
	var before: int = all[-1].picture if all.size() > 0 else 0
	all.append({"at": Vector3(tower.x, WardCity.WALL_TOP + y, tower.z + wall(tower, y - size.y / 2.0).y + 1.2), "size": size,
		"picture": (before + 1 + int(r.next() * (PICTURES - 1))) % PICTURES, "pace": 0.05 + 0.9 * fposmod(all.size() * GOLDEN, 1.0), "tower": tower})

static func draw_advert(kit: WardKit, it: Dictionary) -> void:
	kit.box(it.at - Vector3(0, 0, 0.4), Vector3(it.size.x + FRAME * 2.0, it.size.y + FRAME * 2.0, 0.8), WardCity.PAINT, WardCity.Role.WHITE, WardCity.EXACT)
	kit.box(it.at, Vector3(it.size.x, it.size.y, 0.3), WardCity.PAINT, WardCity.Role.AD, {"exact": true, "random": (it.picture + it.pace) / PICTURES})
