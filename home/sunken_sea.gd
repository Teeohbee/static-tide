class_name SunkenSea
extends RefCounted
# What still shows of the ward round Home: the top storeys of what stood tallest in 16 metres of water, left to the
# weather and the leaves

const Role := WardPalette.Role
const EXACT := {"exact": true}
const BED := -16.0
const STOREY := WardKit.STOREY
const CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

static func build(b: WardKit) -> void:
	# The one your eye goes to: flats with a wood growing out of them, and the crane that never finished the job
	block(b, Vector2(25, 35), Vector2(13, 10), 11.4, -0.35, 0.03, 8, "wallC", 1.0, 5.4)
	tower_crane(b, Vector2(54, 27), 21.0, 2.9, 0.06, 17.0, 0.12, true)
	block(b, Vector2(-24, 62), Vector2(13, 9), 2.3, 0.25, 0.0, 31, "wallB", 0.5)
	b.push(-24, 0, 62, 0.25)
	b._roof_tank(Vector3(9.4, 2.3, -4.0), 1.3, WardRng.new(4))
	b.pop()
	block(b, Vector2(50, 66), Vector2(12, 12), 7.4, -0.2, -0.05, 34, "tarp3", 0.7)
	block(b, Vector2(46, -30), Vector2(12, 10), 9.0, -0.2, 0.0, 36, "slab", 0.7)
	tower_crane(b, Vector2(-39, 80), 18.0, 0.5, 0.09, 16.0, 0.08)
	_clock_tower(b, Vector2(6, 78), 19.0, -0.25, 0.05)
	_picture_house(b, Vector2(-44, 40), -0.83)
	_gasholder(b, Vector2(-78, 30), 10.0, 11.0)
	_expressway(b)
	_harbour_crane(b, Vector2(-46, -2), 0.5)

# A block of flats, dead and overgrown. at: its near left corner. green: how far gone, 0 to 1.
# lower: the height one half has fallen to, if any
static func block(b: WardKit, at: Vector2, size: Vector2, top: float, turn: float, lean: float, seed_value: int, paint: String, green: float, lower := NAN) -> void:
	var r := WardRng.new(seed_value)
	b.push(at.x, 0, at.y, turn)
	b.push(0, 0, 0, 0, 0, lean)
	var halves := [[0.0, size.x, top]] if is_nan(lower) else [[0.0, size.x * 0.58, top], [size.x * 0.58, size.x, lower]]
	for half: Array in halves:
		var from: float = half[0]
		var wide: float = half[1] - from
		var high: float = half[2]
		b.push(from, 0, 0)
		b.box(Vector3(wide / 2.0, (high + BED) / 2.0, -size.y / 2.0), Vector3(wide, high - BED, size.y), paint, Role.WALL, EXACT)
		for side in 4:
			var reach := wide if side % 2 == 0 else size.y
			var corner: Vector3 = [Vector3.ZERO, Vector3(wide, 0, 0), Vector3(wide, 0, -size.y), Vector3(0, 0, -size.y)][side]
			b.push(corner.x, 0, corner.z, side * PI / 2.0)
			_dead_front(b, reach, high, r)
			_broken_edge(b, reach, high, paint, r)
			_creeper(b, reach, high, green, r)
			b.pop()
		_roof_wood(b, Vector2(wide, size.y), high, green, r)
		b.pop()
	b.pop()
	b.pop()

static func _dead_front(b: WardKit, wide: float, top: float, r: WardRng) -> void:
	var bays := maxi(1, roundi(wide / 2.7))
	for k in range(-1, floori((top + 0.2) / STOREY) + 1):
		var y := k * STOREY + WardKit.FIRST_FLOOR
		if y > top - 0.3:
			continue
		b.box(Vector3(wide / 2.0, y, 0.06), Vector3(wide, 0.22, 0.3), "slab", Role.WALL, EXACT)
		if y + 2.3 > top:
			continue
		for i in bays:
			var x := (i + 0.5) * wide / bays
			var kind := r.next()
			if kind < 0.16:
				continue
			if kind < 0.42:  # A balcony, its rail hanging off
				b.box(Vector3(x, y + 0.1, 0.55), Vector3(1.9, 0.14, 1.1), "slab", Role.WALL)
				b.box(Vector3(x + 0.1, y + 0.62, 1.05), Vector3(1.8, 0.06, 0.06), "rust", Role.METAL, {"turn_z": (r.next() - 0.5) * 0.5})
				b.box(Vector3(x, y + 1.25, 0.03), Vector3(1.1, 2.0, 0.1), "nboard", Role.TANK, EXACT)
			else:
				b.box(Vector3(x, y + 1.5, 0.02), Vector3(1.55, 1.45, 0.09), "slab", Role.WALL, EXACT)
				b.box(Vector3(x, y + 1.5, 0.05), Vector3(1.3, 1.2, 0.09), "nboard", Role.TANK, EXACT)
				if kind > 0.86:
					b.box(Vector3(x + 0.2, y + 1.3, 0.11), Vector3(1.5, 0.16, 0.04), "wood", Role.WOOD, {"turn_z": 0.4})

# What's left of the parapet
static func _broken_edge(b: WardKit, wide: float, top: float, paint: String, r: WardRng) -> void:
	var x := 0.0
	while x < wide - 0.4:
		var long := minf(0.8 + r.next() * 2.2, wide - x)
		if r.next() < 0.7:
			var high := 0.35 + r.next() * 0.65
			b.box(Vector3(x + long / 2.0, top + high / 2.0, -0.14), Vector3(long, high, 0.26), paint, Role.WALL, EXACT)
		x += long

static func _creeper(b: WardKit, wide: float, top: float, green: float, r: WardRng) -> void:
	for i in roundi(wide / 2.2 * green):
		var x := r.next() * wide
		var falls := (0.35 + r.next() * 0.65) * maxf(top, 1.0)
		var paint := "leaf1" if r.next() < 0.6 else "leaf2"
		var y := top + 0.2
		var size := 0.85 + r.next() * 0.5
		while y > top - falls:
			b.ball(Vector3(x + (r.next() - 0.5) * 0.5, y, 0.2), Vector3(size, size * 0.85, 0.4), paint, Role.LEAF, {"lump": 0.35, "sides": 6, "sway": 0.04})
			y -= size * 1.05
			size *= 0.84
			if size < 0.3:
				break

static func _roof_wood(b: WardKit, size: Vector2, top: float, green: float, r: WardRng) -> void:
	for i in roundi(size.x * size.y / 11.0 * green):
		b.plant(Vector3(0.8 + r.next() * (size.x - 1.6), top, -0.8 - r.next() * (size.y - 1.6)), 1.1 + r.next() * 1.0, roundi(r.next() * 900))
	for i in roundi(size.x * size.y / 34.0 * green):
		tree(b, Vector3(1.4 + r.next() * (size.x - 2.8), top - 0.1, -1.4 - r.next() * (size.y - 2.8)), 2.4 + r.next() * 2.4, r)

static func tree(b: WardKit, at: Vector3, high: float, r: WardRng) -> void:
	var lean := Vector3((r.next() - 0.5) * 0.9, high * 0.62, (r.next() - 0.5) * 0.7)
	b.tube(at, at + lean, 0.2, 0.11, "wood2", Role.WOOD)
	for i in 4:
		var a := i * 1.7 + r.next()
		var out := Vector3(cos(a) * high * 0.27, high * (0.66 + r.next() * 0.3), sin(a) * high * 0.27)
		b.tube(at + lean * 0.8, at + out, 0.09, 0.05, "wood2", Role.WOOD)
		b.ball(at + out + Vector3(0, high * 0.05, 0), Vector3(high * 0.27, high * 0.2, high * 0.27), "leaf1" if i % 2 else "leaf2", Role.LEAF, {"lump": 0.4, "sides": 7, "sway": 0.1})

# A tower crane left where it stopped. droop: how far its jib hangs, in radians
static func tower_crane(b: WardKit, at: Vector2, high: float, turn: float, lean: float, reach: float, droop: float, is_lit := false) -> void:
	const HALF := 0.8
	const STEP := 2.0
	b.push(at.x, 0, at.y, turn)
	b.push(0, 0, 0, 0, 0, lean)
	for corner: Vector2 in CORNERS:
		b.box(Vector3(corner.x * HALF, (high - 4.0) / 2.0, corner.y * HALF), Vector3(0.2, high + 4.0, 0.2), "crane", Role.METAL, EXACT)
	for i in roundi(high / STEP):
		var y := i * STEP
		for side: float in [-1.0, 1.0]:
			var way := 1.0 if i % 2 else -1.0
			b.tube(Vector3(-HALF * way, y, side * HALF), Vector3(HALF * way, y + STEP, side * HALF), 0.07, 0.07, "crane2")
			b.tube(Vector3(side * HALF, y, -HALF * way), Vector3(side * HALF, y + STEP, HALF * way), 0.07, 0.07, "crane2")
	b.box(Vector3(0, high, 0), Vector3(2.3, 0.5, 2.3), "crane2", Role.METAL, EXACT)
	b.box(Vector3(1.0, high + 1.2, 1.3), Vector3(1.6, 1.9, 1.5), "sheet2", Role.SHEET)
	b.box(Vector3(1.85, high + 1.4, 1.3), Vector3(0.06, 1.0, 1.1), "nboard", Role.TANK, EXACT)
	var peak := Vector3(0, high + 5.0, 0)
	for corner: Vector2 in CORNERS:
		b.tube(Vector3(corner.x * 0.7, high, corner.y * 0.7), peak, 0.1, 0.1, "crane")
	b.push(0, high + 0.6, 0, 0, 0, -droop)
	for side: float in [-0.55, 0.55]:
		b.box(Vector3(reach / 2.0, 0, side), Vector3(reach, 0.16, 0.16), "crane", Role.METAL, EXACT)
	b.box(Vector3(reach / 2.0 - 0.5, 1.05, 0), Vector3(reach - 1.0, 0.16, 0.16), "crane", Role.METAL, EXACT)
	for i in roundi(reach / 1.6):
		for side: float in [-0.55, 0.55]:
			b.tube(Vector3(i * 1.6, 0, side), Vector3(i * 1.6 + 0.8, 1.05, 0), 0.05, 0.05, "crane2")
			b.tube(Vector3(i * 1.6 + 0.8, 1.05, 0), Vector3(minf(i * 1.6 + 1.6, reach), 0, side), 0.05, 0.05, "crane2")
	var tip := b.frame() * Vector3(reach * 0.72, 1.05, 0)
	var hook := b.frame() * Vector3(reach * 0.62, 0, 0)
	if is_lit:
		b.lamp(Vector3(reach, 0.5, 0), 0.22, "nred", 1.0)
	b.pop()
	for side: float in [-0.5, 0.5]:
		b.box(Vector3(-2.9, high + 0.6, side), Vector3(5.8, 0.18, 0.18), "crane", Role.METAL, EXACT)
	b.box(Vector3(-4.9, high + 0.2, 0), Vector3(1.6, 1.9, 1.5), "slab", Role.TANK, EXACT)
	b.tube(peak, b.frame().affine_inverse() * tip, 0.04, 0.04, "cable", Role.CABLE)
	b.tube(peak, Vector3(-5.4, high + 0.7, 0), 0.04, 0.04, "cable", Role.CABLE)
	for i in 5:
		b.plant(Vector3((i - 2) * 0.5, 1.0 + i * high * 0.19, 0.8 - 0.4 * (i % 2)), 1.5 - i * 0.18, i + 60)
	b.pop()
	b.pop()
	b.tube(hook, Vector3(hook.x, hook.y - 5.0, hook.z), 0.035, 0.035, "cable", Role.CABLE)
	b.box(Vector3(hook.x, hook.y - 5.3, hook.z), Vector3(0.5, 0.7, 0.35), "rust", Role.METAL)

# A dockside crane, its legs under water and its arm still up
static func _harbour_crane(b: WardKit, at: Vector2, turn: float) -> void:
	b.push(at.x, 0, at.y, turn)
	for corner: Vector2 in CORNERS:
		b.tube(Vector3(corner.x * 3.4, -8, corner.y * 2.8), Vector3(corner.x * 1.7, 7.5, corner.y * 1.5), 0.28, 0.22, "tank")
		b.tube(Vector3(corner.x * 2.55, 0.0, corner.y * 2.15).lerp(Vector3(corner.x * 3.4, -8, corner.y * 2.8), 0.06), Vector3(corner.x * 2.42, 1.0, corner.y * 2.05), 0.33, 0.31, "4a5a3c", Role.TANK)
	for z: float in [-2.2, 2.2]:
		b.tube(Vector3(-2.6, 0.7, z), Vector3(1.9, 6.0, z * 0.75), 0.1, 0.1, "rust")
		b.box(Vector3(0, 2.6, z), Vector3(4.8, 0.3, 0.3), "tank", Role.METAL, EXACT)
	b.box(Vector3(0, 7.7, 0), Vector3(5.0, 0.6, 4.2), "tank", Role.METAL, EXACT)
	b.box(Vector3(-0.9, 9.6, 0), Vector3(3.8, 3.2, 3.0), "sheet3", Role.SHEET, EXACT)
	b.box(Vector3(-0.9, 11.3, 0), Vector3(4.2, 0.25, 3.4), "rust", Role.SHEET)
	b.box(Vector3(1.03, 9.9, 0), Vector3(0.06, 1.1, 2.0), "nboard", Role.TANK, EXACT)
	var tip := Vector3(11.5, 20.0, 0)
	for side: float in [-0.9, 0.9]:
		b.tube(Vector3(1.0, 8.6, side), tip, 0.17, 0.11, "tank")
		b.tube(Vector3(-0.6, 11.4, side), Vector3(-2.2, 15.2, side * 0.6), 0.14, 0.14, "tank")
	for i in 6:
		var t := (i + 0.5) / 6.5
		var on := Vector3(1.0, 8.6, 0).lerp(tip, t)
		b.box(on, Vector3(0.12, 0.12, 1.8 * (1.0 - t * 0.8)), "tank", Role.METAL, EXACT)
	b.tube(Vector3(-2.2, 15.2, 0), tip, 0.05, 0.05, "cable", Role.CABLE)
	b.tube(tip, tip - Vector3(0, 11.0, 0), 0.04, 0.04, "cable", Role.CABLE)
	b.box(tip - Vector3(0, 11.3, 0), Vector3(0.5, 0.8, 0.4), "rust", Role.METAL)
	for i in 7:
		b.plant(Vector3(-2.2 + i * 0.7, 7.9 + 0.3 * (i % 2), 1.6), 1.2, 70 + i)
	b.pop()

static func _clock_tower(b: WardKit, at: Vector2, high: float, turn: float, lean: float) -> void:
	const HALF := 2.3
	b.push(at.x, 0, at.y, turn + PI)
	b.push(0, 0, 0, 0, 0, lean)
	b.box(Vector3(0, (high + BED) / 2.0, 0), Vector3(HALF * 2.0, high - BED, HALF * 2.0), "wallC", Role.WALL, EXACT)
	for corner: Vector2 in CORNERS:
		b.box(Vector3(corner.x * HALF, (high + BED) / 2.0, corner.y * HALF), Vector3(0.7, high - BED, 0.7), "wallB", Role.WALL, EXACT)
	for y: float in [5.5, high - 5.4, high]:
		b.box(Vector3(0, y, 0), Vector3(HALF * 2.0 + 1.1, 0.45, HALF * 2.0 + 1.1), "wallB", Role.WALL, EXACT)
	for side in 4:
		b.push(0, high - 2.7, 0, side * PI / 2.0)
		b.tube(Vector3(0, 0, HALF), Vector3(0, 0, HALF + 0.22), 1.95, 1.95, "wood2", Role.WOOD, {"sides": 20, "exact": true})
		b.tube(Vector3(0, 0, HALF + 0.2), Vector3(0, 0, HALF + 0.3), 1.68, 1.68, "cloth1", Role.TANK, {"sides": 20, "exact": true})
		b.box(Vector3(-0.35, 0.3, HALF + 0.36), Vector3(0.16, 1.05, 0.06), "nboard", Role.TANK, {"turn_z": 0.85, "exact": true})
		b.box(Vector3(0.32, -0.55, HALF + 0.36), Vector3(0.12, 1.45, 0.06), "nboard", Role.TANK, {"turn_z": 0.5, "exact": true})
		for y: float in [-6.6, -10.0]:
			b.box(Vector3(0, y, HALF + 0.03), Vector3(0.9, 2.1, 0.1), "nboard", Role.TANK, EXACT)
		b.pop()
	b.pillar(Vector3(0, high + 0.2, 0), HALF * 1.45, 0.12, 4.2, "tarp1", Role.SHEET, {"sides": 4})
	b.tube(Vector3(0, high + 4.2, 0), Vector3(0, high + 6.0, 0), 0.07, 0.04, "steel")
	var r := WardRng.new(5)
	for i in 9:
		b.ball(Vector3(-HALF + 0.3 + r.next() * 1.3, 0.6 + i * 1.25, HALF + 0.25), Vector3(1.15 - i * 0.08, 0.95, 0.5), "leaf1" if i % 2 else "leaf2", Role.LEAF, {"lump": 0.35, "sides": 6})
	b.pop()
	b.pop()

# The top of a picture house: the steps of its front, and its sign with the lights out
static func _picture_house(b: WardKit, at: Vector2, turn: float) -> void:
	b.push(at.x, 0, at.y, turn + PI)
	b.box(Vector3(0, -6.5, -6), Vector3(18, 19.0, 11), "wallC", Role.WALL, EXACT)
	for i in 4:
		var wide := 13.0 - i * 3.0
		b.box(Vector3(0, -3.0 + i * 0.95, 0.2 + i * 0.12), Vector3(wide, 12.0 + i * 1.9, 0.9), "wallB" if i % 2 == 0 else "cloth4", Role.WALL, EXACT)
	b.box(Vector3(0, 5.6, 1.1), Vector3(1.9, 14.2, 1.5), "cloth2", Role.SHEET, EXACT)
	b.tube(Vector3(0, 12.7, 0.35), Vector3(0, 12.7, 1.85), 0.95, 0.95, "cloth2", Role.SHEET, {"sides": 14, "exact": true, "joined": true})
	for i in 6:
		WardPeriod.lettering(b, "CINEMA"[i], Vector3(0, 10.9 - i * 1.55, 1.95), 1.15, "tarp3", "nboard", Role.TANK)
	var r := WardRng.new(9)
	_roof_wood(b, Vector2(8, 9), 3.0, 0.6, r)
	b.push(-9, 0, 0)
	_roof_wood(b, Vector2(8, 9), 3.0, 0.5, r)
	_creeper(b, 6.0, 3.0, 1.0, r)
	b.pop()
	b.pop()

static func _gasholder(b: WardKit, at: Vector2, radius: float, high: float) -> void:
	const POSTS := 14
	var tops: Array[Vector3] = []
	for i in POSTS:
		var a := TAU * i / POSTS
		tops.append(Vector3(at.x + cos(a) * radius, high, at.y + sin(a) * radius))
	for i in POSTS:
		var here := tops[i]
		if i == 4:
			continue
		b.tube(Vector3(here.x, -6, here.z), here, 0.3, 0.24, "rust")
		var next := tops[(i + 1) % POSTS]
		if i == 3 or i == 9:
			continue
		for y: float in [high, high * 0.5]:
			b.tube(Vector3(here.x, y, here.z), Vector3(next.x, y, next.z), 0.17, 0.17, "rust")
		b.tube(Vector3(here.x, high * 0.5, here.z), next, 0.06, 0.06, "rust")
	b.pillar(Vector3(at.x, -4, at.y), radius * 0.9, radius * 0.9, 5.0, "tank", Role.TANK, {"sides": 24, "exact": true})
	b.pillar(Vector3(at.x, 1.0, at.y), radius * 0.9, 0.6, 1.4, "tank", Role.TANK, {"sides": 24, "exact": true})
	for i in 6:
		b.plant(Vector3(at.x + cos(i * 1.1) * 5.0, 1.4, at.y + sin(i * 1.1) * 5.0), 2.2, i + 20)

# The expressway, a stretch of it gone, with what was on it still on it
static func _expressway(b: WardKit) -> void:
	const CARS := ["sheet2", "cloth4", "cabin", "sheet1", "cloth2", "tank"]
	var r := WardRng.new(6)
	for i in 9:
		if i in [3, 4]:
			continue
		var at := Vector3(74 + i * 1.2, 5.6, -44.0 + i * 15.0)
		var tilt := 0.1 if i == 2 else -0.08 if i == 5 else 0.0
		b.push(at.x, at.y, at.z, 0, tilt)
		b.box(Vector3.ZERO, Vector3(9, 0.9, 14.6), "slab", Role.WALL, EXACT)
		b.box(Vector3(-4.4, 0.8, 0), Vector3(0.25, 0.7, 14.6), "wallB", Role.WALL, EXACT)
		for k in 2:
			if r.next() < 0.75:
				_car(b, Vector3(-3.0 + k * 1.2, 0.45, -5.0 + k * 6.0 + r.next() * 3.0), (r.next() - 0.5) * 0.5, r.pick(CARS))
		for k in 3:
			b.plant(Vector3(-4.5, 0.6 - k * 0.5, -5.0 + r.next() * 10.0), 1.5, i * 3 + k)
		b.pop()
		b.box(Vector3(at.x, -4.0, at.z), Vector3(2.2, 18.6, 1.8), "wallC", Role.WALL, EXACT)

static func _car(b: WardKit, at: Vector3, turn: float, paint: String) -> void:
	b.push(at.x, at.y, at.z, turn)
	b.box(Vector3(0, 0.55, 0), Vector3(1.7, 0.6, 4.1), paint, Role.TANK, EXACT)
	b.box(Vector3(0, 1.1, 0.2), Vector3(1.45, 0.55, 2.1), "nboard", Role.TANK, EXACT)
	b.box(Vector3(0, 1.4, 0.2), Vector3(1.4, 0.1, 1.9), paint, Role.TANK, EXACT)
	b.pop()
