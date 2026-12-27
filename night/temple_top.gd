class_name TempleTop
extends RefCounted
# The temple's tower: two roofs and the spire stand clear, the corners of a third break the surface, and the rest goes down into the dark

const Role := WardPalette.Role
const EXACT := {"exact": true}
const LIT := 0.05
const LEAN := Vector2(-0.03, 0.075)
const TILES := "3f5a52"
const EAVES := [10.4, 5.1, -0.45, -6.0]
const REACH := [4.5, 5.4, 6.5, 7.4]
const BODY := [2.3, 2.9, 3.6, 4.4]
const RISE := [2.9, 1.2, 1.2, 1.2]

static func draw(kit: WardKit, at: Vector2) -> void:
	kit.push(at.x, 0, at.y, 0.22, LEAN.x, LEAN.y)
	for i in EAVES.size():
		var foot: float = EAVES[i + 1] + RISE[i + 1] - 0.1 if i + 1 < EAVES.size() else EAVES[i] - 6.0
		_storey(kit, BODY[i], foot, EAVES[i] + 0.1, i)
		_roof(kit, EAVES[i], REACH[i], 0.35 if i == 0 else float(BODY[i - 1]) + 0.1, RISE[i])
		if i < 2:
			_under_the_eaves(kit, EAVES[i], REACH[i], i)
	_spire(kit, EAVES[0] + RISE[0])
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
