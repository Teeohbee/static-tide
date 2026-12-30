class_name WardCity
extends RefCounted
# The city: just across the water, on a sheer white wall, with no way over

const Role := WardPalette.Role
const WALL_TOP := 9.0
const WALL_Z := -125.0
const TRAM_TRACK := 300.0
const WHEEL := Vector3(21, 29, -138)
const EXACT := {"exact": true}
const PAINT := "cwhite"
const CROWD_PAINTS := ["#ffb7c8", "#ffffff", "#ffe08a", "#9fe0ff", "#c9b6ff", "#ff8f7a", "#b6f0d0", "#33405e"]

enum Tower { STEPPED, ROUND, TWIN, SAUCER, TWISTED }

static func build(b: WardKit) -> void:
	b.begin_part("city_wall")
	var r := WardRng.new(41)
	b.box(Vector3(0, 2.5, WALL_Z - 273), Vector3(3200, 13, 546), PAINT, Role.WHITE, EXACT)
	b.box(Vector3(0, WALL_TOP + 0.18, WALL_Z + 0.1), Vector3(3200, 0.36, 0.4), "cstrip", Role.STRIP, EXACT)
	b.box(Vector3(0, 1.2, WALL_Z + 0.1), Vector3(3200, 0.22, 0.3), "cstrip", Role.STRIP, EXACT)
	b.begin_part("city_towers")
	_skyline(b, r)
	b.end_part()
	b.begin_part("city_front")
	_gardens(b)
	b.end_part()
	b.begin_part("city_crowd")
	_crowd(b, r)
	b.end_part()
	b.begin_part("city_front")
	for side: float in [-1.0, 1.0]:
		b.tube(Vector3(21 + side * 8, WALL_TOP, -136), Vector3(21, 29, -137), 0.45, 0.35, PAINT, Role.WHITE, EXACT)
		b.tube(Vector3(21 + side * 8, WALL_TOP, -140), Vector3(21, 29, -139), 0.45, 0.35, PAINT, Role.WHITE, EXACT)
	b.end_part()
	b.end_part()

static func _screen(b: WardKit, at: Vector3, w: float, h: float, cell: int) -> void:
	b.box(at - Vector3(0, 0, 0.4), Vector3(w + 1.2, h + 1.2, 0.8), PAINT, Role.WHITE, EXACT)
	b.box(at, Vector3(w, h, 0.3), PAINT, Role.AD, {"exact": true, "random": (cell + 0.5) / 8.0})

static func _tuft(b: WardKit, r: WardRng, at: Vector3, w: float, count: int) -> void:
	for i in count:
		var centre := at + Vector3((float(i) / maxi(count - 1, 1) - 0.5) * w, 0.8 + r.next() * 0.8, (r.next() - 0.5) * 1.5)
		b.ball(centre, Vector3(1.5 + r.next() * 1.1, 1.4 + r.next() * 1.2, 1.4), "cgreen", Role.GARDEN, {"sides": 6, "lump": 0.2})

static func _tower(b: WardKit, r: WardRng, x: float, z: float, w: float, h: float, kind: Tower, sides := 20) -> void:
	var paint := "city" if r.next() < 0.5 else "city2"
	var foot := Vector3(x, WALL_TOP, z)
	match kind:
		Tower.STEPPED:
			var y := WALL_TOP
			var s := w
			for share: float in [0.38, 0.27, 0.2, 0.15]:
				b.box(Vector3(x, y + h * share / 2.0, z), Vector3(s, h * share, s * 0.8), paint, Role.CITY, EXACT)
				y += h * share
				b.box(Vector3(x, y + 0.15, z), Vector3(s + 0.7, 0.5, s * 0.8 + 0.7), "cstrip", Role.STRIP, EXACT)
				_tuft(b, r, Vector3(x, y + 0.3, z + s * 0.36), s * 0.86, maxi(3, roundi(s / 3.0)))
				s *= 0.78
			b.pillar(Vector3(x, y, z), 0.8, 0.1, h * 0.16, PAINT, Role.WHITE, EXACT)
		Tower.ROUND:
			b.pillar(foot, w * 0.5, w * 0.4, h, paint, Role.CITY, {"sides": sides, "exact": true})
			for i in range(1, 6):
				var radius := w * (0.5 - 0.1 * i / 5.0) + 0.35
				b.pillar(foot + Vector3(0, h * i / 5.0 - 0.3, 0), radius, radius, 0.55, "cstrip", Role.STRIP, {"sides": sides, "exact": true})
			b.ball(foot + Vector3(0, h, 0), Vector3(w * 0.4, w * 0.34, w * 0.4), PAINT, Role.CITY, {"sides": 12})
			b.pillar(foot + Vector3(0, h + w * 0.3, 0), 0.5, 0.06, h * 0.18, PAINT, Role.WHITE, {"sides": 5, "exact": true})
		Tower.TWIN:
			b.box(foot + Vector3(-w * 0.34, h * 0.5, 0), Vector3(w * 0.34, h, w * 0.6), paint, Role.CITY, EXACT)
			b.box(foot + Vector3(w * 0.34, h * 0.43, 0), Vector3(w * 0.34, h * 0.86, w * 0.6), paint, Role.CITY, EXACT)
			for f: float in [0.35, 0.62]:
				b.box(foot + Vector3(0, h * f, 1), Vector3(w * 0.9, 2.4, w * 0.55), PAINT, Role.WHITE, EXACT)
				_tuft(b, r, foot + Vector3(0, h * f + 1.2, w * 0.2), w * 0.34, 3)
				b.box(foot + Vector3(0, h * f - 1.3, w * 0.31), Vector3(w, 0.35, 0.35), "cstrip", Role.STRIP, EXACT)
			_tuft(b, r, foot + Vector3(w * 0.34, h * 0.86, w * 0.2), w * 0.3, 3)
		Tower.SAUCER:
			b.pillar(foot, w * 0.22, w * 0.16, h * 0.86, paint, Role.CITY, {"sides": 14, "exact": true})
			b.pillar(foot + Vector3(0, h * 0.7, 0), w * 0.2, w * 0.62, h * 0.05, PAINT, Role.WHITE, {"sides": 24, "exact": true})
			b.pillar(foot + Vector3(0, h * 0.75, 0), w * 0.63, w * 0.63, 0.8, "cstrip", Role.STRIP, {"sides": 24, "exact": true})
			b.pillar(foot + Vector3(0, h * 0.755, 0), w * 0.6, w * 0.34, h * 0.06, paint, Role.CITY, {"sides": 24, "exact": true})
			b.pillar(foot + Vector3(0, h * 0.86, 0), w * 0.1, 0.1, h * 0.22, PAINT, Role.WHITE, EXACT)
		Tower.TWISTED:
			const SLICES := 12
			for i in SLICES:
				var s := w * (1.0 - i * 0.028)
				b.box(foot + Vector3(0, h * (i + 0.5) / SLICES, 0), Vector3(s, h / SLICES + 0.02, s), paint, Role.CITY,
					{"exact": true, "turn_y": -0.5 + i * 0.085})
			b.pillar(foot + Vector3(0, h, 0), 1.0, 0.1, h * 0.12, PAINT, Role.WHITE, EXACT)

static func _skyline(b: WardKit, r: WardRng) -> void:
	_tower(b, r, 0, -166, 20, 96, Tower.STEPPED)
	_screen(b, Vector3(-1, 51, -155.6), 17, 30, 0)
	_screen(b, Vector3(17, 47, -168), 12, 21, 4)
	b.box(Vector3(17, 30, -176), Vector3(15, 62, 14), PAINT, Role.CITY, EXACT)
	_tower(b, r, -19, -162, 15, 70, Tower.ROUND)
	_screen(b, Vector3(-30, 96, -182), 17, 30, 2)
	_tower(b, r, -37, -196, 24, 128, Tower.TWISTED)
	_tower(b, r, 17, -212, 24, 150, Tower.ROUND)
	_tower(b, r, 38, -184, 24, 112, Tower.TWIN)
	_screen(b, Vector3(37, 92, -174.4), 21, 37, 1)
	_screen(b, Vector3(38, 44, -172), 18, 24, 6)
	_tower(b, r, 63, -176, 22, 86, Tower.STEPPED)
	_screen(b, Vector3(62, 64, -165), 15, 24, 5)
	_tower(b, r, 84, -205, 26, 142, Tower.SAUCER)
	_tower(b, r, -62, -180, 24, 104, Tower.TWIN)
	_tower(b, r, -88, -206, 28, 150, Tower.ROUND)
	_tower(b, r, 4, -262, 30, 186, Tower.TWISTED)
	_tower(b, r, 56, -258, 28, 164, Tower.TWISTED)
	_tower(b, r, 104, -168, 24, 92, Tower.ROUND)
	_tower(b, r, -112, -170, 26, 96, Tower.STEPPED)
	_screen(b, Vector3(-112, 60, -157), 16, 26, 3)
	_screen(b, Vector3(-60, 66, -171), 14, 24, 6)
	for i in 30:
		var side := 1.0 if i % 2 else -1.0
		var x := side * (135 + i * 17 + r.next() * 12.0)
		var z := -165.0 - r.next() * 90.0
		var w := 20.0 + r.next() * 12.0
		var h := 60.0 + r.next() * 110.0
		_tower(b, r, x, z, w, h, int(r.next() * 5.0) as Tower, 12)
		if i < 10:
			_screen(b, Vector3(side * (130 + i * 18), 40.0 + r.next() * 30.0, -150), 13, 22, i % 8)

static func _gardens(b: WardKit) -> void:
	for dome: Vector2 in [Vector2(-9, 6.5), Vector2(7, 4.6), Vector2(46, 8), Vector2(-48, 8), Vector2(88, 7), Vector2(-90, 7)]:
		var at := Vector3(dome.x, WALL_TOP, -144)
		b.ball(at, Vector3(dome.y, dome.y * 0.9, dome.y), PAINT, Role.CITY, {"sides": 14})
		b.pillar(at, dome.y + 0.4, dome.y + 0.4, 0.6, "cstrip", Role.STRIP, {"sides": 18, "exact": true})
	for i in 44:
		var x := -150.0 + i * 7.0
		b.pillar(Vector3(x, WALL_TOP, -129), 0.12, 0.1, 2.6, PAINT, Role.WHITE, {"sides": 5, "exact": true})
		b.ball(Vector3(x, WALL_TOP + 3.2, -129), Vector3.ONE * 1.25, "cgreen", Role.GARDEN, {"sides": 7})
		b.ball(Vector3(x + 3.5, WALL_TOP + 2.7, -126.6), Vector3.ONE * 0.42, "cstrip", Role.STRIP, {"sides": 6})
		b.pillar(Vector3(x + 3.5, WALL_TOP, -126.6), 0.07, 0.07, 2.4, PAINT, Role.WHITE, {"sides": 4, "exact": true})
	b.box(Vector3(0, 31.4, -141), Vector3(3200, 0.9, 3.4), PAINT, Role.WHITE, EXACT)
	b.box(Vector3(0, 30.8, -139.3), Vector3(3200, 0.3, 0.3), "cstrip", Role.STRIP, EXACT)
	for i in range(-9, 12):
		b.pillar(Vector3(i * 24 + 9, WALL_TOP, -141), 0.6, 1.3, 22, PAINT, Role.WHITE, {"sides": 8, "exact": true})

static func _crowd(b: WardKit, r: WardRng) -> void:
	for i in 560:
		var x := -55.0 + r.next() * 140.0 if i < 430 else (r.next() - 0.5) * 520.0
		var z := -126.0 - r.next() * r.next() * 11.0
		var h := 1.75 + r.next() * 0.4
		b.box(Vector3(x, WALL_TOP + h / 2.0, z), Vector3(0.62, h, 0.4), r.pick(CROWD_PAINTS), Role.CROWD, EXACT)
		b.box(Vector3(x, WALL_TOP + h + 0.18, z), Vector3(0.36, 0.36, 0.3), "#8a6048", Role.CROWD, {"exact": true, "random": b.last_random()})

# --- What moves over there, each about its own origin ---

static func wheel(b: WardKit) -> void:
	const RADIUS := 17.0
	const PIECES := 40
	for z: float in [-1.2, 1.2]:
		for i in PIECES:
			var a := float(i) / PIECES * WardMesher.TURN
			var c := float(i + 1) / PIECES * WardMesher.TURN
			b.tube(Vector3(cos(a) * RADIUS, sin(a) * RADIUS, z), Vector3(cos(c) * RADIUS, sin(c) * RADIUS, z), 0.42, 0.42, "cstrip",
				Role.STRIP, {"sides": 4, "open": true, "exact": true})
	for i in 16:
		var a := i / 16.0 * WardMesher.TURN
		var out := Vector3(cos(a), sin(a), 0)
		b.tube(Vector3.ZERO, out * RADIUS, 0.16, 0.16, "cstrip", Role.STRIP, {"sides": 3, "open": true, "exact": true})
		b.ball(out * (RADIUS + 1.2), Vector3.ONE * 1.15, PAINT, Role.WHITE, {"sides": 8})
	b.pillar(Vector3(0, 0, -1.6), 1.2, 1.2, 0.01, PAINT, Role.WHITE, {"sides": 8})
	b.ball(Vector3.ZERO, Vector3(1.5, 1.5, 1.7), PAINT, Role.WHITE, {"sides": 9})

static func tram(b: WardKit) -> void:
	for i in 3:
		b.box(Vector3(i * 11 - 11, 0, 0), Vector3(10.4, 3, 2.7), PAINT, Role.WHITE, EXACT)
		b.box(Vector3(i * 11 - 11, 0.35, 1.38), Vector3(9.6, 1.2, 0.08), "cstrip", Role.STRIP, EXACT)
	for x: float in [16.4, -16.4]:
		b.ball(Vector3(x, -0.1, 0), Vector3(1.8, 1.5, 1.35), PAINT, Role.WHITE, {"sides": 8})

static func airship(b: WardKit) -> void:
	b.ball(Vector3.ZERO, Vector3(14, 4.8, 4.8), PAINT, Role.WHITE, {"sides": 18})
	b.box(Vector3(0, 0, 4.72), Vector3(17, 5.4, 0.5), PAINT, Role.AD, {"exact": true, "random": 0.94})
	b.box(Vector3(0, -5.2, 0), Vector3(5, 1.1, 1.8), PAINT, Role.WHITE, EXACT)
	b.box(Vector3(0, -5.8, 0), Vector3(5.4, 0.25, 2), "cstrip", Role.STRIP, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(-12.6, side * 2.6, 0), Vector3(3.4, 3.2, 0.3), PAINT, Role.WHITE, EXACT)

static func move(city: Node3D, t: float) -> void:
	(city.get_node("Wheel") as Node3D).rotation.z = t * 0.055
	var ship: Node3D = city.get_node("Airship")
	ship.position = Vector3(2.0 + 17.0 * sin(t * 0.021 + 0.2), 84.0 + 2.0 * sin(t * 0.13), -152)
	ship.rotation.y = 0.1 * sin(t * 0.05)
	for i in 3:
		var x := fposmod(t * (-12.0 if i == 1 else 14.0) + i * 96 + 40, TRAM_TRACK) - TRAM_TRACK / 2.0
		(city.get_node("Tram%d" % (i + 1)) as Node3D).position = Vector3(x, 33.8, -141.9 if i == 1 else -140.1)
