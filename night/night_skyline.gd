class_name NightSkyline
extends RefCounted
# The towers round the flooded ward and the adverts hung on them: along local x, facing local z

enum Shape { STEPPED, ROUND, TWIN, SAUCER, TWISTED, BLOCK, SLOPED, DOME, PYRAMID, BRIDGED, ARCH }  # The first five are WardCity.Tower's
enum Light { AMBER, CREAM, COLD, PINK, DARK }  # In the order of TOWER_LIGHTS, in ward_surface.gdshaderinc
enum Finish { WINDOWS, BANDS, CROWN }  # How it lights up, in the order ward_surface.gdshaderinc has them
enum Sign { BARS, SHAPES, WORD }
enum Size { LOW, MIDDLE, THIN, GIANT }

const SIZES := {
	Size.LOW: {"wide": Vector2(35, 55), "high": Vector2(20, 40), "shapes": [Shape.BLOCK, Shape.SLOPED, Shape.DOME, Shape.PYRAMID]},
	Size.MIDDLE: {"wide": Vector2(19, 27), "high": Vector2(55, 85), "shapes": [Shape.STEPPED, Shape.ROUND, Shape.TWIN, Shape.SAUCER, Shape.TWISTED, Shape.BLOCK, Shape.SLOPED, Shape.BRIDGED]},
	Size.THIN: {"wide": Vector2(8, 12), "high": Vector2(85, 125), "shapes": [Shape.ROUND, Shape.BLOCK, Shape.STEPPED, Shape.SLOPED]},
	Size.GIANT: {"wide": Vector2(32, 40), "high": Vector2(186, 194), "shapes": [Shape.STEPPED, Shape.ROUND, Shape.TWISTED, Shape.SLOPED]},
}
const BRIDGED_WIDE := Vector2(34, 44)
const TALLER := {Shape.DOME: 1.4, Shape.PYRAMID: 1.6}  # Or they'd be lost among the blocks
const SPIRES := {Shape.STEPPED: 1.16, Shape.ROUND: 1.22, Shape.TWISTED: 1.12}  # How far up they reach, for each metre of a giant
const ARCH_HIGH := Vector2(48, 62)
const ARCH_DEEP := 9.0  # Or its far side would fill the opening from an angle
const ARCH_EVERY := 3  # Gaps, so that there's only sky to see through it
const SLOPES_FROM := 0.68  # The share of its height where a sloped one's low side ends
const ODD := [Shape.SAUCER, Shape.SLOPED, Shape.DOME, Shape.PYRAMID, Shape.BRIDGED]

# Low and warm by the way home, odd in the middle, tall and cold far out. "odd" is how often one of ODD is asked for
const EAST := {"lights": {Light.AMBER: 0.50, Light.CREAM: 0.38, Light.COLD: 0.05, Light.DARK: 0.07}, "odd": 0.2, "signs": 0.5, "gaps": 0.65, "taller": 0.35,
	"front": {Size.LOW: 0.62, Size.MIDDLE: 0.30, Size.THIN: 0.08}, "back": {Size.MIDDLE: 0.85, Size.THIN: 0.15}}
const MIDDLE := {"lights": {Light.PINK: 0.56, Light.AMBER: 0.24, Light.CREAM: 0.08, Light.COLD: 0.05, Light.DARK: 0.07}, "odd": 0.6, "signs": 0.7, "gaps": 1.0, "taller": 1.0,
	"front": {Size.LOW: 0.35, Size.MIDDLE: 0.50, Size.THIN: 0.15}, "back": {Size.MIDDLE: 0.60, Size.THIN: 0.25, Size.GIANT: 0.15}}
const WEST := {"lights": {Light.COLD: 0.68, Light.CREAM: 0.14, Light.DARK: 0.18}, "odd": 0.1, "signs": 0.45, "gaps": 1.0, "taller": 1.0,
	"front": {Size.LOW: 0.16, Size.MIDDLE: 0.38, Size.THIN: 0.46}, "back": {Size.MIDDLE: 0.35, Size.THIN: 0.40, Size.GIANT: 0.25}}
const BY_THE_LANTERN := {"lights": {Light.COLD: 0.35, Light.DARK: 0.65}, "odd": 0.1, "signs": 0.0, "gaps": 1.0, "taller": 0.35,
	"front": {Size.LOW: 0.50, Size.MIDDLE: 0.40, Size.THIN: 0.10}, "back": {Size.MIDDLE: 0.80, Size.THIN: 0.20}}
const LANTERN_AT := Vector2(-450, -330)  # Along the west side, seen from the way in to it
const EAST_FROM := -150.0
const WEST_FROM := -420.0
const BLENDS := 60.0
const FINISHED := 0.2  # The share with bands or a crown, of those that may have one
const CROWN := 0.16  # The share of its height that a crown takes
const HIGHEST := 260.0  # A crowned one carries its height as a share of this
const FRONT := {"z": -44.0, "taller": 0.0, "share": 0.95, "sizes": "front"}
const BACK := {"z": -112.0, "taller": 30.0, "share": 0.8, "sizes": "back"}
const BETWEEN := Vector2(2.0, 14.0)
const GAPS_EVERY := Vector2(130.0, 240.0)
const GAPS := Vector2(30.0, 60.0)
const GIANTS_APART := 240.0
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

const SIGN_FOOT := 3.0
const SIGN_SHORTEST := 9.0
const LETTER := 3.4
const LETTER_STEP := 1.25  # Letters to the next one down
const WORDS := ["OLUX", "KIVO", "NEMA", "VODA", "TAMI", "RUKO"]
const WORDS_NEED := 22.0  # How wide a wall must be to carry one
const SIGN_FAILS := 0.25

# --- Towers ---

# Each is where, how wide and high, its size, shape and light, and which row it's in
static func towers(r: WardRng, from: float, to: float, is_west := false) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var gaps := _gaps(r, from, to, is_west)
	for row: Dictionary in [FRONT, BACK]:
		var x := from
		var last := {"shape": -1, "light": -1}
		var giant := {"shape": -1, "light": -1, "x": from - GIANTS_APART * 0.5}
		while true:
			var it := _tower(r, row, _district(r, x, is_west), last, giant, x - giant.x > GIANTS_APART)
			x += it.wide / 2.0
			for i in gaps.size():
				var gap := gaps[i]
				if x + it.wide / 2.0 > gap.x and x - it.wide / 2.0 < gap.y:
					x = gap.y + it.wide / 2.0
					if row == FRONT and i % ARCH_EVERY == 1:
						all.append(_arch(r, _district(r, gap.x, is_west), gap))
			if x + it.wide / 2.0 > to:
				break
			it.x = x
			it.finish = _finish(r, it, last)
			all.append(it)
			last = it
			if it.size == Size.GIANT:
				giant = it
			x += it.wide / 2.0 + lerpf(BETWEEN.x, BETWEEN.y, r.next())
	return all

# Which part of town this is: near an edge it may be either
static func _district(r: WardRng, x: float, is_west: bool) -> Dictionary:
	var at := x + (r.next() - 0.5) * BLENDS
	if is_west and x > LANTERN_AT.x and x < LANTERN_AT.y:
		return BY_THE_LANTERN
	return WEST if is_west or at < WEST_FROM else MIDDLE if at < EAST_FROM else EAST

# Stretches of open sky, the same in both rows
static func _gaps(r: WardRng, from: float, to: float, is_west: bool) -> Array[Vector2]:
	var all: Array[Vector2] = []
	var x := from
	while true:
		x += lerpf(GAPS_EVERY.x, GAPS_EVERY.y, r.next()) * _district(r, x, is_west).gaps
		var wide := lerpf(GAPS.x, GAPS.y, r.next())
		if x + wide > to:
			return all
		all.append(Vector2(x, x + wide))
		x += wide
	return all

# Never the shape of the one before, nor a giant the shape or light of the last giant
static func _tower(r: WardRng, row: Dictionary, district: Dictionary, last: Dictionary, giant: Dictionary, may_be_giant: bool) -> Dictionary:
	var sizes: Dictionary = district[row.sizes].duplicate()
	for size: Size in district[row.sizes]:
		if size == Size.GIANT and not may_be_giant or SIZES[size].shapes == [last.shape]:
			sizes.erase(size)
	var size: Size = _one_of(r, sizes)
	var befores := [last, giant] if size == Size.GIANT else [last]
	var kind: Dictionary = SIZES[size]
	var light := _light(r, district.lights, [giant.light, Light.DARK] if size == Size.GIANT else [])
	var shapes: Array = kind.shapes.filter(func(one: Shape) -> bool: return befores.all(func(it: Dictionary) -> bool: return it.shape != one))
	var odd := shapes.filter(func(one: Shape) -> bool: return one in ODD)
	var shape: Shape = r.pick(odd if r.next() < district.odd and not odd.is_empty() else shapes)
	var wide: Vector2 = BRIDGED_WIDE if shape == Shape.BRIDGED else kind.wide
	return {"row": row, "size": size, "light": light, "own": r.next(), "z": row.z - r.next() * 22.0, "shape": shape,
		"district": district, "wide": lerpf(wide.x, wide.y, r.next()), "high": _high(r, size, shape) + (0.0 if size == Size.GIANT else row.taller * district.taller)}

# A giant is measured to the tip of its spire, which has to stay on the screen
static func _high(r: WardRng, size: Size, shape: Shape) -> float:
	var high: Vector2 = SIZES[size].high
	return lerpf(high.x, high.y, r.next()) * TALLER.get(shape, 1.0) / (SPIRES.get(shape, 1.0) if size == Size.GIANT else 1.0)

static func _arch(r: WardRng, district: Dictionary, gap: Vector2) -> Dictionary:
	return {"row": FRONT, "size": Size.MIDDLE, "district": district, "light": _light(r, district.lights, [Light.DARK]), "own": r.next(), "z": FRONT.z - 11.0, "shape": Shape.ARCH, "finish": Finish.WINDOWS,
		"x": (gap.x + gap.y) / 2.0, "wide": minf(gap.y - gap.x - 4.0, 44.0), "high": lerpf(ARCH_HIGH.x, ARCH_HIGH.y, r.next())}

static func _light(r: WardRng, shares: Dictionary, but_not: Array) -> Light:
	var lights := shares.duplicate()
	for light: Light in but_not:
		lights.erase(light)
	return _one_of(r, lights) as Light

# The dark ones stay dark, and no two in a row stand out
static func _finish(r: WardRng, it: Dictionary, last: Dictionary) -> Finish:
	var chance := r.next()
	if chance > FINISHED or it.light == Light.DARK or it.shape == Shape.SAUCER or last.get("finish", Finish.WINDOWS) != Finish.WINDOWS:
		return Finish.WINDOWS
	return Finish.BANDS if chance < FINISHED / 2.0 else Finish.CROWN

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
	var own: float = it.high / HIGHEST if it.finish == Finish.CROWN else it.own
	return 1.0 + (it.light + (it.finish + 0.05 + 0.9 * own) / Finish.size()) / Light.size()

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
		Shape.SLOPED:
			return Vector2(it.wide if share < SLOPES_FROM else 0.0, _deep(it) / 2.0)
	return Vector2.ZERO

static func _deep(it: Dictionary) -> float:
	return ARCH_DEEP if it.shape == Shape.ARCH else minf(it.wide * 0.8, DEEPEST)

static func draw_tower(kit: WardKit, r: WardRng, it: Dictionary) -> void:
	kit.shared_random = random_for(it)
	var paint := "city" if it.own < 0.5 else "city2"
	kit.push(it.x, WardCity.WALL_TOP, it.z)
	match it.shape:
		Shape.BLOCK:
			_block(kit, r, it, paint)
		Shape.SLOPED:
			_sloped(kit, it, paint)
		Shape.DOME:
			_dome(kit, it, paint)
		Shape.PYRAMID:
			_pyramid(kit, it, paint)
		Shape.BRIDGED:
			_bridged(kit, it, paint)
		Shape.ARCH:
			_archway(kit, it, paint)
	kit.pop()
	if it.shape <= Shape.TWISTED:
		WardCity._tower(kit, r, it.x, it.z, it.wide, it.high, it.shape, 12)
	kit.shared_random = -1.0

static func _block(kit: WardKit, r: WardRng, it: Dictionary, paint: String) -> void:
	var deep := _deep(it)
	kit.box(Vector3(0, it.high / 2.0, 0), Vector3(it.wide, it.high, deep), paint, WardCity.Role.CITY, WardCity.EXACT)
	_ledge(kit, it.high, it.wide, deep)
	kit.box(Vector3((r.next() - 0.5) * it.wide * 0.5, it.high + 2.0, 0), Vector3(it.wide * 0.3, 4.0, deep * 0.5), WardCity.PAINT, WardCity.Role.WHITE, WardCity.EXACT)

static func _ledge(kit: WardKit, up: float, wide: float, deep: float) -> void:
	kit.box(Vector3(0, up, 0), Vector3(wide + 0.7, 0.6, deep + 0.7), "cstrip", WardCity.Role.STRIP, WardCity.EXACT)

static func _sloped(kit: WardKit, it: Dictionary, paint: String) -> void:
	var half: float = it.wide / 2.0
	var side := 1.0 if fposmod(it.own * 10.0, 1.0) < 0.5 else -1.0
	var low := Vector2(-half * side, it.high * SLOPES_FROM)
	var top := Vector2(half * side, it.high)
	_front(kit, [Vector2(low.x, 0), low, top, Vector2(top.x, 0)], it, paint)
	var middle := (low + top) / 2.0
	for edge: float in [-0.5, 0.5]:
		kit.box(Vector3(middle.x, middle.y, _deep(it) * edge), Vector3(low.distance_to(top) + 0.7, 0.7, 0.7), "cstrip", WardCity.Role.STRIP,
			{"exact": true, "turn_z": atan((top.y - low.y) / (top.x - low.x))})

static func _dome(kit: WardKit, it: Dictionary, paint: String) -> void:
	var base: float = it.high * 0.4
	kit.box(Vector3(0, base / 2.0, 0), Vector3(it.wide, base, DEEPEST), paint, WardCity.Role.CITY, WardCity.EXACT)
	_ledge(kit, base, it.wide, DEEPEST)
	kit.ball(Vector3(0, base, 0), Vector3(it.wide * 0.4, it.high - base, DEEPEST * 0.48), paint, WardCity.Role.CITY, {"sides": 14})
	kit.pillar(Vector3(0, it.high - 0.5, 0), 0.7, 0.1, it.high * 0.25, WardCity.PAINT, WardCity.Role.WHITE, {"sides": 5, "exact": true})

static func _pyramid(kit: WardKit, it: Dictionary, paint: String) -> void:
	const STEPS := 5
	var step: float = it.high / STEPS
	for i in STEPS:
		var share := 1.0 - i * 0.19
		kit.box(Vector3(0, step * (i + 0.5), 0), Vector3(it.wide * share, step, DEEPEST * share), paint, WardCity.Role.CITY, WardCity.EXACT)
		_ledge(kit, step * (i + 1), it.wide * share, DEEPEST * share)

static func _bridged(kit: WardKit, it: Dictionary, paint: String) -> void:
	var leg: float = it.wide * 0.27
	var out: float = (it.wide - leg) / 2.0
	for side: float in [-1.0, 1.0]:
		var high: float = it.high * (1.0 if side < 0.0 else 0.88)
		kit.box(Vector3(out * side, high / 2.0, 0), Vector3(leg, high, leg), paint, WardCity.Role.CITY, WardCity.EXACT)
		kit.box(Vector3(out * side, high, 0), Vector3(leg + 0.7, 0.6, leg + 0.7), "cstrip", WardCity.Role.STRIP, WardCity.EXACT)
	var up: float = it.high * 0.66
	kit.box(Vector3(0, up, 0), Vector3(it.wide - leg * 2.0, 5.0, leg * 0.6), paint, WardCity.Role.CITY, WardCity.EXACT)
	for y: float in [-2.6, 2.6]:
		kit.box(Vector3(0, up + y, 0), Vector3(it.wide - leg * 2.0, 0.5, leg * 0.6 + 0.6), "cstrip", WardCity.Role.STRIP, WardCity.EXACT)

static func _archway(kit: WardKit, it: Dictionary, paint: String) -> void:
	const BENDS := 8
	var half: float = it.wide / 2.0
	var opening := half * 0.5
	var springs: float = it.high * 0.7 - opening
	var inside := PackedVector2Array([Vector2(opening, 0)])
	for i in BENDS + 1:
		inside.append(Vector2(0, springs) + Vector2.from_angle(PI * i / BENDS) * opening)
	inside.append(Vector2(-opening, 0))
	_front(kit, PackedVector2Array([Vector2(-half, 0), Vector2(-half, it.high), Vector2(half, it.high), Vector2(half, 0)]) + inside, it, paint)
	_ledge(kit, it.high, it.wide, _deep(it))
	for i in inside.size() - 1:
		var along := inside[i + 1] - inside[i]
		var at := (inside[i] + inside[i + 1]) / 2.0
		kit.box(Vector3(at.x, at.y, _deep(it) / 2.0), Vector3(along.length() + 0.5, 1.2, 1.2), "cstrip", WardCity.Role.STRIP, {"exact": true, "turn_z": along.angle(), "joined": i > 0})

# A building cut to an outline as it's seen from the front
static func _front(kit: WardKit, shape: PackedVector2Array, it: Dictionary, paint: String) -> void:
	var half := _deep(it) / 2.0
	kit.start(paint, WardCity.Role.CITY)
	var corners := Geometry2D.triangulate_polygon(shape)
	for side: float in [-1.0, 1.0]:
		var rim := []
		for p in shape:
			rim.append(kit.vertex(Vector3(p.x, p.y, half * side), Vector3(0, 0, side), p.x + it.wide / 2.0, p.y, it.wide, it.high))
		for i in range(0, corners.size(), 3):
			kit.triangle(rim[corners[i]], rim[corners[i + 1]], rim[corners[i + 2]])
	var turn := 1.0 if Geometry2D.is_polygon_clockwise(shape) else -1.0
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var out := Vector3(a.y - b.y, b.x - a.x, 0).normalized() * turn
		var along := a.distance_to(b)
		kit.quad(kit.vertex(Vector3(a.x, a.y, -half), out, 0, a.y, half * 2.0, it.high), kit.vertex(Vector3(a.x, a.y, half), out, half * 2.0, a.y, half * 2.0, it.high),
			kit.vertex(Vector3(b.x, b.y, half), out, half * 2.0, a.y + along, half * 2.0, it.high), kit.vertex(Vector3(b.x, b.y, -half), out, 0, a.y + along, half * 2.0, it.high))

# --- Adverts ---

# Each is where, size, picture and pace: 0 to 1, slow to quick
static func adverts(r: WardRng, on: Array[Dictionary]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var since_huge := 0
	for tower in on:
		if r.next() > tower.row.share or tower.district == BY_THE_LANTERN:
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
		var room := maxf(minf(tower.high - _head(tower), HUNG_UP_TO) - low - size.y, 0.0)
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

# Adverts keep off a crown
static func _head(tower: Dictionary) -> float:
	return tower.high * CROWN + 1.0 if tower.finish == Finish.CROWN else HEAD

static func _fits(tower: Dictionary, bottom: float, size: Vector2) -> bool:
	return bottom + size.y < tower.high - _head(tower) + 0.01 and size.x + FRAME * 2.0 < wall(tower, bottom + size.y).x

static func _hang(all: Array[Dictionary], r: WardRng, tower: Dictionary, y: float, size: Vector2) -> void:
	var before: int = all[-1].picture if all.size() > 0 else 0
	all.append({"at": Vector3(tower.x, WardCity.WALL_TOP + y, tower.z + wall(tower, y - size.y / 2.0).y + 1.2), "size": size,
		"picture": (before + 1 + int(r.next() * (PICTURES - 1))) % PICTURES, "pace": 0.05 + 0.9 * fposmod(all.size() * GOLDEN, 1.0), "tower": tower})

static func draw_advert(kit: WardKit, it: Dictionary) -> void:
	kit.box(it.at - Vector3(0, 0, 0.4), Vector3(it.size.x + FRAME * 2.0, it.size.y + FRAME * 2.0, 0.8), WardCity.PAINT, WardCity.Role.WHITE, WardCity.EXACT)
	kit.box(it.at, Vector3(it.size.x, it.size.y, 0.3), WardCity.PAINT, WardCity.Role.AD, {"exact": true, "random": (it.picture + it.pace) / PICTURES})

# --- Signs ---

# Neon down a front tower's edge, low over the water and clear of its adverts. Each is where, size, kind, paint and whether it's failing
static func signs(r: WardRng, on: Array[Dictionary], hung: Array[Dictionary]) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for tower in on:
		if tower.row != FRONT or r.next() > tower.district.signs:
			continue
		var kind: Sign = Sign.WORD if tower.wide > WORDS_NEED and r.next() < 0.5 else r.pick([Sign.BARS, Sign.SHAPES])
		var word: String = WORDS[all.size() % WORDS.size()]
		var size := Vector2(4.4, word.length() * LETTER * LETTER_STEP + 1.0) if kind == Sign.WORD else Vector2(3.6, minf(14.0 + r.next() * 12.0, tower.high - HEAD - SIGN_FOOT - 0.5))
		var side := 1.0 if r.next() < 0.5 else -1.0
		var paint: String = "nred" if tower.light == Light.AMBER or r.next() < 0.5 else "namber"
		var fails := r.next() < SIGN_FAILS
		var wall_there := wall(tower, SIGN_FOOT + size.y)
		if wall_there.x < size.x + 2.0 or size.y < SIGN_SHORTEST or SIGN_FOOT + size.y > tower.high - HEAD:
			continue
		for way: float in [side, -side]:
			var at := Vector3(tower.x + way * (wall_there.x - size.x - 1.0) / 2.0, WardCity.WALL_TOP + SIGN_FOOT + size.y / 2.0, tower.z + wall(tower, SIGN_FOOT).y + 0.8)
			if hung.any(func(it: Dictionary) -> bool: return it.tower == tower and _touch(it, at, size)):
				continue
			all.append({"at": at, "size": size, "kind": kind, "word": word, "paint": paint, "fails": fails, "comes_on": r.next() * 0.4, "tower": tower})
			break
	return all

static func _touch(advert: Dictionary, at: Vector3, size: Vector2) -> bool:
	var apart: Vector2 = (advert.size + size) / 2.0 + Vector2.ONE * (FRAME + 0.5)
	return absf(advert.at.x - at.x) < apart.x and absf(advert.at.y - at.y) < apart.y

static func draw_sign(kit: WardKit, it: Dictionary) -> void:
	var state := WardKit.Tube.FAILING if it.fails else WardKit.Tube.STEADY
	var half: Vector2 = it.size / 2.0
	kit.push(it.at.x, it.at.y, it.at.z)
	kit.box(Vector3(0, 0, -0.3), Vector3(it.size.x, it.size.y, 0.4), "nboard", WardCity.Role.WHITE, WardCity.EXACT)
	match it.kind:
		Sign.BARS:
			for x: float in [-0.85, 0.85]:
				kit.neon([Vector3(x, -half.y + 1.0, 0.2), Vector3(x, half.y - 1.0, 0.2)] as Array[Vector3], 0.5, it.paint, it.comes_on, state)
		Sign.SHAPES:
			var count := floori((it.size.y - 1.0) / 3.0)
			for i in count:
				_neon_shape(kit, it, Vector2(0, half.y - 0.5 - (it.size.y - 1.0) * (i + 0.5) / count), 4 if i % 2 else 10, state)
		Sign.WORD:
			for i: int in it.word.length():
				_letter(kit, it, half.y - 0.5 - LETTER * (LETTER_STEP * i + 1.1), i, state)
	kit.pop()

static func _neon_shape(kit: WardKit, it: Dictionary, at: Vector2, corners: int, state: WardKit.Tube) -> void:
	var ring: Array[Vector3] = []
	for i in corners + 1:
		var p := at + Vector2.from_angle(TAU * i / corners) * 1.2
		ring.append(Vector3(p.x, p.y, 0.2))
	kit.neon(ring, 0.36, it.paint, it.comes_on, state)

# Only the second letter fails, or it couldn't be read
static func _letter(kit: WardKit, it: Dictionary, foot: float, number: int, state: WardKit.Tube) -> void:
	var k := LETTER / 6.0
	for stroke: Array in WardGlyphs.STROKES[it.word[number]]:
		var bent: Array[Vector3] = []
		for i in range(0, stroke.size(), 2):
			bent.append(Vector3((float(stroke[i]) - 2.0) * k, foot + float(stroke[i + 1]) * k, 0.2))
		kit.neon(bent, 0.36, it.paint, it.comes_on, state if number == 1 else WardKit.Tube.STEADY)
