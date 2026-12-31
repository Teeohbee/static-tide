class_name TempleTop
extends RefCounted
# The temple: the tower's top two roofs, its spire and the roof of its gate stand clear, and the yard between them lies below

const Role := WardPalette.Role
const EXACT := {"exact": true}
const LIT := 0.05
const TURN := 0.22  # The yard runs this way from the tower, towards Washline
const SOLID := Vector2(13.2, 13.2)  # The third roof, whose corners break the surface
const LEAN := Vector2(-0.03, 0.075)
const TILES := "3f5a52"
const EAVES := [10.4, 5.1, -0.45]
const REACH := [4.5, 5.4, 6.5]
const BODY := [2.3, 2.9, 3.6]
const RISE := [2.9, 1.2, 1.2]
const TERRACE := -5.0
const YARD := -6.2
const GROUND := -14.9
const TERRACE_ENDS := 10.0
const YARD_ENDS := 29.0
const YARD_HALF := 10.5
const YARD_MIDDLE := 13.0
const MURK := Vector2(23.0, 33.0)  # As the street's, from the yard's middle
const GATE := 26.0  # From the tower to the gate
const GATE_SIZE := Vector2(11.6, 5.0)
const GATE_EAVES := 2.7
const TREAD := 0.5
const LANTERNS := [[12.6, true, true], [17.0, true, true], [21.4, true, false]]  # How far along the path, and which of the pair still burns

# So far out from the tower at `at`, along the yard
static func along(at: Vector2, out: float) -> Vector2:
	return at + Vector2.DOWN.rotated(-TURN) * out

static func yard(at: Vector2) -> PackedVector2Array:
	return Transform2D(-TURN, at) * PackedVector2Array([Vector2(-YARD_HALF, -TERRACE_ENDS), Vector2(YARD_HALF, -TERRACE_ENDS), Vector2(YARD_HALF, YARD_ENDS),
		Vector2(4.0, YARD_ENDS), Vector2(4.0, 38.5), Vector2(-4.0, 38.5), Vector2(-4.0, YARD_ENDS), Vector2(-YARD_HALF, YARD_ENDS)])

static func draw(kit: WardKit, at: Vector2) -> void:
	kit.push(at.x, 0, at.y, TURN)
	_yard(kit)
	_gate(kit)
	kit.pop()
	kit.push(at.x, 0, at.y, TURN, LEAN.x, LEAN.y)
	for i in EAVES.size():
		var foot: float = EAVES[i + 1] + RISE[i + 1] - 0.1 if i + 1 < EAVES.size() else EAVES[i] - 6.0
		_storey(kit, BODY[i], foot, EAVES[i] + 0.1, i)
		_roof(kit, EAVES[i], REACH[i], 0.35 if i == 0 else float(BODY[i - 1]) + 0.1, RISE[i])
		if i < 2:
			_under_the_eaves(kit, EAVES[i], REACH[i], i)
	_spire(kit, EAVES[0] + RISE[0])
	kit.pop()

static func _yard(kit: WardKit) -> void:
	var foot := GROUND - 0.4
	kit.box(Vector3(0, (TERRACE + foot) / 2.0, 0), Vector3(TERRACE_ENDS * 2.0, TERRACE - foot, TERRACE_ENDS * 2.0), "slab", Role.WALL, EXACT)
	kit.box(Vector3(0, (YARD + foot) / 2.0, (TERRACE_ENDS + YARD_ENDS) / 2.0), Vector3(YARD_HALF * 2.0, YARD - foot, YARD_ENDS - TERRACE_ENDS), "slab", Role.WALL, EXACT)
	kit.box(Vector3(0, YARD + 0.03, (TERRACE_ENDS + YARD_ENDS) / 2.0), Vector3(3.4, 0.1, YARD_ENDS - TERRACE_ENDS), "cloth1", Role.WALL, EXACT)
	_steps(kit, TERRACE, YARD, TERRACE_ENDS, 6.0)
	_steps(kit, YARD, GROUND, YARD_ENDS, 6.4)
	for side: float in [-1.0, 1.0]:
		var middle := (TERRACE_ENDS + YARD_ENDS) / 2.0
		_wall(kit, Vector3(side * (YARD_HALF - 0.3), YARD, middle), YARD_ENDS - TERRACE_ENDS, PI / 2.0)
		_wall(kit, Vector3(side * 7.9, YARD, YARD_ENDS - 0.4), 4.8, 0.0)
		for i in 2:
			_wall(kit, Vector3(side * 6.6, TERRACE, TERRACE_ENDS - 0.4 - i * 19.2), 6.4, 0.0, 1.0)
		for it: Array in LANTERNS:
			_stone_lantern(kit, Vector3(side * 2.9, YARD, it[0]), it[1] if side < 0.0 else it[2])
		_pavilion(kit, Vector3(side * 7.0, YARD, 17.5))
		for i in 8:
			_path_light(kit, Vector3(side * 1.95, YARD + 0.3, lerpf(TERRACE_ENDS + 2.0, YARD_ENDS - 0.8, i / 7.0)))

static func _steps(kit: WardKit, from: float, to: float, z: float, wide: float) -> void:
	var count := ceili((from - to) / 0.5)
	for i in count:
		var top := from - (i + 1) * (from - to) / (count + 1)
		kit.box(Vector3(0, (top + to) / 2.0 - 0.2, z + (i + 0.5) * TREAD), Vector3(wide, top - to + 0.4, TREAD), "cloth1" if i % 2 else "slab", Role.WALL, EXACT)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * (wide / 2.0 + 0.3), (from + to) / 2.0 - 0.1, z + count * TREAD / 2.0), Vector3(0.6, from - to, count * TREAD), "slab", Role.WALL, EXACT)
		for i in range(0, count, 4):
			_path_light(kit, Vector3(side * (wide / 2.0 + 0.3), (from + to) / 2.0 - 0.1 + (from - to) / 2.0 + 0.2, z + (i + 0.5) * TREAD))

static func _path_light(kit: WardKit, at: Vector3) -> void:
	kit.box(at, Vector3(0.42, 0.36, 0.42), "ff9c4a", Role.NEON, {"exact": true, "random": LIT})

static func _wall(kit: WardKit, at: Vector3, long: float, turn: float, high := 1.8) -> void:
	kit.push(at.x, at.y, at.z, turn)
	kit.box(Vector3(0, high / 2.0, 0), Vector3(long, high, 0.5), "wallB", Role.WALL, EXACT)
	kit.box(Vector3(0, high + 0.12, 0), Vector3(long + 0.3, 0.26, 1.1), TILES, Role.SHEET, EXACT)
	kit.pop()

static func _stone_lantern(kit: WardKit, at: Vector3, burns: bool) -> void:
	kit.pillar(at, 0.42, 0.3, 0.3, "slab", Role.WALL, {"sides": 6, "exact": true})
	kit.pillar(at, 0.2, 0.18, 1.7, "slab", Role.WALL, {"sides": 6, "exact": true})
	kit.box(at + Vector3(0, 2.05, 0), Vector3(0.95, 0.9, 0.95), "ffb45e" if burns else "nboard", Role.NEON if burns else Role.TANK, {"exact": true, "random": LIT})
	kit.pillar(at + Vector3(0, 2.4, 0), 0.8, 0.12, 0.55, "slab", Role.WALL, {"sides": 6, "exact": true})

# A bell on one side of the yard, and the empty frame of its pair on the other
static func _pavilion(kit: WardKit, at: Vector3) -> void:
	kit.push(at.x, at.y, at.z)
	kit.box(Vector3(0, 0.12, 0), Vector3(4.4, 0.24, 4.4), "slab", Role.WALL, EXACT)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			kit.pillar(Vector3(x, 0.24, z), 0.18, 0.16, 1.56, "hull", Role.WOOD, {"sides": 6, "exact": true})
	_roof(kit, 1.7, 2.8, 0.3, 1.2)
	if at.x < 0.0:
		kit.pillar(Vector3(0, 0.6, 0), 0.8, 0.5, 1.4, "sheet3", Role.METAL, {"sides": 10, "exact": true})
	kit.pop()

static func _gate(kit: WardKit) -> void:
	kit.push(0, 0, GATE)
	for x: float in [-4.2, 4.2]:
		kit.pillar(Vector3(x, YARD, 0), 0.5, 0.42, GATE_EAVES - YARD, "nred", Role.TANK, {"sides": 8, "exact": true})
		kit.pillar(Vector3(x, YARD, 0), 0.75, 0.7, 0.7, "slab", Role.WALL, {"sides": 8, "exact": true})
	for y: float in [0.55, 1.85]:
		kit.box(Vector3(0, y, 0), Vector3(10.6, 0.6, 0.55), "nred", Role.TANK, EXACT)
	kit.box(Vector3(0, 1.2, 0.1), Vector3(2.2, 0.9, 0.7), "nboard", Role.TANK, EXACT)
	kit.box(Vector3(0, GATE_EAVES - 0.3, 0), Vector3(10.2, 0.5, 1.0), "hull", Role.WOOD, EXACT)
	for i in 7:
		kit.box(Vector3((i - 3) * 1.6, GATE_EAVES - 0.08, 0), Vector3(0.26, 0.3, GATE_SIZE.y * 0.8), "hull", Role.WOOD, EXACT)
	_gable(kit)
	for hung: Vector2 in [Vector2(-2.7, 1.3), Vector2(2.7, 1.3), Vector2(-2.7, -1.3), Vector2(2.7, -1.3)]:
		var at := Vector3(hung.x, 1.35, hung.y)
		kit.tube(at, at + Vector3(0, 1.4, 0), 0.04, 0.04, "nboard")
		kit.ball(at, Vector3(0.46, 0.58, 0.46), "nred", Role.NEON, {"sides": 10, "random": LIT})
	kit.pop()

# The gate's roof: two tiled slopes to a ridge that lifts at its ends
static func _gable(kit: WardKit) -> void:
	const ACROSS := 8
	const UP := 3
	const RISES := 2.0
	var half := GATE_SIZE / 2.0
	var point := func(t: float, up: float, lower: float) -> Vector3:
		return Vector3(t * half.x * lerpf(1.0, 0.9, up), GATE_EAVES + RISES * pow(up, 1.4) + 0.7 * pow(absf(t), 3.0) - lower, half.y * (1.0 - up))
	for turn: float in [0.0, PI]:
		kit.push(0, 0, 0, turn)
		for under: bool in [false, true]:
			kit.start("hull" if under else TILES, Role.WOOD if under else Role.SHEET, {"random": 0.4})
			var out := Vector3(0, -1, 0.3).normalized() if under else Vector3(0, half.y, RISES).normalized()
			var first := -1
			for j in UP + 1:
				for i in ACROSS + 1:
					var t := 2.0 * i / ACROSS - 1.0
					var index := kit.vertex(point.call(t, float(j) / UP, 0.28 if under else 0.0), out, t * half.x, j, half.x * 2.0, half.y)
					first = index if first < 0 else first
			for j in UP:
				for i in ACROSS:
					var q := first + j * (ACROSS + 1) + i
					kit.quad(q, q + 1, q + ACROSS + 2, q + ACROSS + 1)
		for i in ACROSS:
			var a := 2.0 * i / ACROSS - 1.0
			var b := 2.0 * (i + 1) / ACROSS - 1.0
			kit.tube(point.call(a, 0.0, 0.14), point.call(b, 0.0, 0.14), 0.16, 0.16, "hull", Role.WOOD, {"sides": 4, "open": true, "exact": true, "joined": i > 0})
			if turn == 0.0:
				kit.tube(point.call(a, 1.0, -0.1), point.call(b, 1.0, -0.1), 0.24, 0.24, "2f4640", Role.SHEET, {"sides": 5, "open": i > 0 and i < ACROSS - 1, "exact": true, "joined": i > 0})
			if i > 0:
				kit.tube(point.call(a, 0.0, 0.0), point.call(a, 1.0, 0.0), 0.08, 0.08, "2f4640", Role.SHEET, {"sides": 4, "open": true, "exact": true})
		for t: float in [-1.0, 1.0]:
			kit.tube(point.call(t, 0.0, 0.0), point.call(t, 1.0, 0.0), 0.17, 0.17, "2f4640", Role.SHEET, {"sides": 4, "exact": true})
		kit.pop()

static func _storey(kit: WardKit, half: float, from: float, to: float, number: int) -> void:
	var high := to - from
	kit.box(Vector3(0, (from + to) / 2.0, 0), Vector3(half, high / 2.0, half) * 2.0, "wallB", Role.WALL, EXACT)
	for side in 4:
		kit.push(0, from, 0, side * PI / 2.0)
		for i in 4:
			kit.pillar(Vector3(lerpf(-half, half, i / 3.0), 0, half), 0.2, 0.18, high, "hull", Role.WOOD, {"sides": 6, "exact": true})
		for y: float in [0.25, high - 0.75, high - 0.2]:
			kit.box(Vector3(0, y, half + 0.05), Vector3(half * 2.0, 0.24, 0.24), "hull", Role.WOOD, EXACT)
		for i in 3:
			var x := (i - 1) * half * 2.0 / 3.0
			var is_lit := (number == 0 and side != 2 and not (side == 1 and i == 2)) or (number == 2 and side != 2 and i != 1)
			var pane := Vector3(half * 0.46, high - 1.5, 0.08)
			kit.box(Vector3(x, high / 2.0 - 0.2, half + 0.04), pane, "8f4614" if is_lit else "nboard", Role.NEON if is_lit else Role.TANK, {"exact": true, "random": LIT})
			for bar: float in [-0.25, 0.0, 0.25]:
				kit.box(Vector3(x + bar * pane.x, high / 2.0 - 0.2, half + 0.1), Vector3(0.05, pane.y, 0.05), "wood2", Role.WOOD, EXACT)
		_balcony(kit, half + 0.75, 0.05, side == 1 and number == 0)
		kit.pop()

static func _balcony(kit: WardKit, out: float, y: float, is_broken: bool) -> void:
	kit.box(Vector3(0, y, out - 0.35), Vector3(out * 2.0, 0.14, 0.8), "wood2", Role.WOOD, EXACT)
	for i in 7:
		kit.box(Vector3(lerpf(-out, out, i / 6.0), y + 0.4, out), Vector3(0.1, 0.8, 0.1), "hull", Role.WOOD, EXACT)
	for high: float in [0.45, 0.82]:
		var long := out * (1.1 if is_broken else 2.0)
		kit.box(Vector3(-out + long / 2.0, y + high, out), Vector3(long, 0.09, 0.09), "hull", Role.WOOD, {"exact": true, "turn_z": -0.08 if is_broken else 0.0})

static func _sweep(t: float, up: float, rise: float) -> float:
	return rise * pow(up, 1.5) + pow(absf(t), 3.0) * 1.2 * (1.0 - up) * (1.0 - up)

# Tiled, curling up at its corners
static func _roof(kit: WardKit, y: float, reach: float, neck: float, rise: float) -> void:
	const ACROSS := 10
	const UP := 4
	const THICK := 0.3
	for side in 4:
		kit.push(0, y, 0, side * PI / 2.0)
		for under: bool in [false, true]:
			kit.start("hull" if under else TILES, Role.WOOD if under else Role.SHEET, {"random": 0.4})
			var out := Vector3(0, -1, 0.2).normalized() if under else Vector3(0, reach - neck, rise).normalized()
			var first := -1
			for j in UP + 1:
				var up := float(j) / UP
				var from := lerpf(reach, neck, up)
				for i in ACROSS + 1:
					var t := 2.0 * i / ACROSS - 1.0
					var high := _sweep(t, up, rise * (0.35 if under else 1.0)) - (THICK if under else 0.0)
					var index := kit.vertex(Vector3(t * from, high, from), out, t * from, up * reach, reach * 2.0, reach)
					first = index if first < 0 else first
			for j in UP:
				for i in ACROSS:
					var q := first + j * (ACROSS + 1) + i
					kit.quad(q, q + 1, q + ACROSS + 2, q + ACROSS + 1)
		for i in ACROSS:
			var a := 2.0 * i / ACROSS - 1.0
			var b := 2.0 * (i + 1) / ACROSS - 1.0
			kit.tube(Vector3(a * reach, _sweep(a, 0, rise) - 0.14, reach), Vector3(b * reach, _sweep(b, 0, rise) - 0.14, reach), 0.17, 0.17, "hull", Role.WOOD, {"sides": 4, "open": true, "exact": true, "joined": i > 0})
			if i > 0:
				_ridge(kit, a, reach, neck, rise, 0.07, "2f4640")
		_ridge(kit, 1.0, reach, neck, rise, 0.19, "2f4640")
		kit.pop()

static func _ridge(kit: WardKit, t: float, reach: float, neck: float, rise: float, thick: float, paint: String) -> void:
	var last := Vector3(t * reach, _sweep(t, 0, rise), reach)
	for j in range(1, 4):
		var from := lerpf(reach, neck, j / 3.0)
		var to := Vector3(t * from, _sweep(t, j / 3.0, rise), from)
		kit.tube(last, to, thick, thick, paint, Role.SHEET, {"sides": 4, "open": true, "exact": true, "joined": j > 1})
		last = to

# Brackets, and a bell at each corner. One lantern has been kept lit
static func _under_the_eaves(kit: WardKit, y: float, reach: float, number: int) -> void:
	for side in 4:
		kit.push(0, y, 0, side * PI / 2.0)
		var corner := Vector3(reach - 0.15, 0.7, reach - 0.15)
		kit.tube(corner, corner - Vector3(0, 0.5, 0), 0.02, 0.02, "steel")
		kit.pillar(corner - Vector3(0, 0.95, 0), 0.24, 0.13, 0.45, "sheet3", Role.METAL, {"sides": 8, "exact": true})
		for i in 5:
			kit.box(Vector3((i - 2) * reach * 0.3, -0.35, reach * 0.72), Vector3(0.24, 0.3, reach * 0.42), "hull", Role.WOOD, EXACT)
		kit.pop()
	if number == 1:
		for lantern: Array in [[-1.9, true], [1.9, false]]:
			var at := Vector3(lantern[0], y - 1.35, reach - 0.7)
			kit.tube(at, at + Vector3(0, 1.3, 0), 0.03, 0.03, "nboard")
			kit.ball(at, Vector3(0.52, 0.66, 0.52), "nred" if lantern[1] else "cloth2", Role.NEON if lantern[1] else Role.TANK, {"sides": 10, "random": LIT})
			for end: float in [-0.76, 0.62]:
				kit.pillar(at + Vector3(0, end, 0), 0.26, 0.26, 0.14, "nboard", Role.TANK, {"sides": 8, "exact": true})

static func _spire(kit: WardKit, from: float) -> void:
	kit.box(Vector3(0, from, 0), Vector3(1.1, 0.5, 1.1), "sheet3", Role.METAL, EXACT)
	kit.pillar(Vector3(0, from, 0), 0.13, 0.07, 6.4, "sheet3")
	for i in 7:
		kit.pillar(Vector3(0, from + 1.0 + i * 0.55, 0), 0.62 - i * 0.055, 0.62 - i * 0.055, 0.14, "sheet3", Role.METAL, {"sides": 12, "exact": true})
	kit.ball(Vector3(0, from + 5.4, 0), Vector3(0.3, 0.42, 0.3), "sheet3", Role.METAL, {"sides": 8})
