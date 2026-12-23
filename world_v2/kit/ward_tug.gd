class_name WardTug
extends RefCounted
# MAVIS: a stubby, over-mended working boat, bow along +x, 8.4 m long. Her skipper is the game's own, so only the
# boathook is here, as a part of its own.

const Role := WardPalette.Role
const LENGTH := 8.4
const FRAMES := 16
const STRAKES := 7
const EXACT := {"exact": true}

static func half_width(t: float) -> float:
	var narrowing := pow(maxf(0.0, 1.0 - pow(maxf(0.0, (t - 0.45) / 0.55), 2.4)), 0.62)
	return 1.42 * narrowing * (0.82 + t * 1.5 if t < 0.12 else 1.0)

static func sheer(t: float) -> float:
	return 0.95 + 0.95 * pow(t, 2.6) + 0.12 * pow(1.0 - t, 3.0)

# A point on the hull: t from stern to bow, k strakes up from the keel
static func hull_point(t: float, k: float) -> Vector3:
	var a := k / STRAKES
	return Vector3(-LENGTH / 2.0 + LENGTH * t + 0.35 * a * t * t, -0.9 + (sheer(t) + 0.9) * a,
		half_width(t) * pow(a, 0.42) * (1.0 + 0.07 * sin(a * 2.6)))

static func build(b: WardKit) -> void:
	_hull(b)
	_deck(b)
	_tyres(b)
	_wheelhouse(b)
	_working_deck(b)
	const SKIPPER_SHAPES := 25
	const SKIPPER_RANDOMS := 37
	b.push(2.42, 0.92, 0.28)
	b.skip(SKIPPER_SHAPES, SKIPPER_RANDOMS)
	b.begin_part("boathook")
	const S := 1.12
	b.tube(Vector3(0.56, 0.02, 0.12) * S, Vector3(0.7, 2.5, 0.08) * S, 0.028, 0.028, "wood", Role.WOOD)
	b.tube(Vector3(0.7, 2.5, 0.08) * S, Vector3(0.86, 2.38, 0.08) * S, 0.03, 0.02, "steel")
	b.end_part()
	b.pop()

static func _hull(b: WardKit) -> void:
	for band: Array in [[0, 3, "hull2"], [3, 6, "hull"], [6, 7, "cabin"]]:
		for side: float in [1.0, -1.0]:
			b.start(band[2], Role.TUG)
			var first := -1
			for k in range(int(band[0]), int(band[1]) + 1):
				for i in FRAMES + 1:
					var t := float(i) / FRAMES
					var p := hull_point(t, k)
					var along := hull_point(minf(1.0, t + 0.02), k) - hull_point(maxf(0.0, t - 0.02), k)
					var up := hull_point(t, minf(STRAKES, k + 0.4)) - hull_point(t, maxf(0.0, k - 0.4))
					var n := -along.cross(up).normalized()
					if n.z < 0.0 and t < 0.9:
						n = -n
					p.z *= side
					n.z *= side
					var index := b.vertex(p, n, t * LENGTH, p.y + 1.0, LENGTH, 3)
					first = index if first < 0 else first
			var row := FRAMES + 1
			for k in int(band[1]) - int(band[0]):
				for i in FRAMES:
					var q := first + k * row + i
					if side > 0.0:
						b.quad(q, q + 1, q + row + 1, q + row)
					else:
						b.quad(q, q + row, q + row + 1, q + 1)
	b.box(Vector3(-LENGTH / 2.0 + 0.03, 0.02, 0), Vector3(0.1, 1.95, 2.2), "hull", Role.TUG)

static func _deck(b: WardKit) -> void:
	for i in FRAMES:
		var t := (i + 0.5) / FRAMES
		b.box(Vector3(-LENGTH / 2.0 + LENGTH * t, sheer(t) - 0.42, 0), Vector3(LENGTH / FRAMES + 0.02, 0.08, half_width(t) * 1.9),
			"wood" if i % 2 else "wood2", Role.WOOD, EXACT)
		for side: float in [-1.0, 1.0]:
			var p := hull_point(float(i) / FRAMES, STRAKES)
			var q := hull_point(float(i + 1) / FRAMES, STRAKES)
			p.z *= side
			q.z *= side
			b.tube(p, q, 0.075, 0.075, "wood2", Role.WOOD)

static func _tyres(b: WardKit) -> void:
	const PIECES := 9
	for t: float in [0.12, 0.3, 0.48, 0.66]:
		for side: float in [-1.0, 1.0]:
			var p := hull_point(t, 5)
			b.push(p.x, p.y - 0.05, side * (p.z + 0.1))
			for i in PIECES:
				var a := float(i) / PIECES * 6.283
				var c := float(i + 1) / PIECES * 6.283
				b.tube(Vector3(cos(a), sin(a), 0) * 0.31, Vector3(cos(c), sin(c), 0) * 0.31, 0.125, 0.125, "rubber", Role.METAL,
					{"sides": 7, "open": true, "exact": true})
			b.tube(Vector3(0, 0.3, 0), Vector3(0, 0.85, -0.05 * side), 0.02, 0.02, "rope", Role.CABLE)
			b.pop()
	for i in 4:
		b.ball(Vector3(LENGTH / 2.0 + 0.12, 1.25 - i * 0.27, 0), Vector3(0.2 - i * 0.012, 0.17, 0.3 - i * 0.03), "rope", Role.CABLE,
			{"sides": 8})
	for plate: Array in [[0.22, 0.9, 0.55, "sheet1", 0.2], [0.41, 0.7, 0.6, "cabin2", 0.35], [0.57, 1.0, 0.42, "sheet3", 0.1]]:
		var p := hull_point(plate[0], 4.6)
		b.box(Vector3(p.x, plate[4] + 0.25, p.z + 0.05), Vector3(plate[1], plate[2], 0.08), plate[3], Role.SHEET,
			{"turn_x": -0.12, "turn_z": 0.03})

static func _wheelhouse(b: WardKit) -> void:
	b.push(-0.55, 0.72, 0, 0, 0, -0.035)
	b.box(Vector3(0, 0.62, 0), Vector3(2.7, 1.25, 1.75), "cabin", Role.TUG)
	b.box(Vector3(0.35, 1.98, 0), Vector3(1.75, 1.55, 1.6), "cabin", Role.TUG)
	b.box(Vector3(0.35, 2.83, 0), Vector3(2.25, 0.14, 2.05), "cabin2", Role.TUG)
	b.box(Vector3(0.42, 2.95, 0), Vector3(1.7, 0.12, 1.5), "cabin2", Role.TUG)
	b.box(Vector3(0.35, 2.2, 0.8), Vector3(1.45, 0.72, 0.08), "frame", Role.WOOD)
	for x: float in [-0.02, 0.7]:
		b.box(Vector3(x, 2.2, 0.84), Vector3(0.6, 0.58, 0.07), "lit", Role.LIT, EXACT)
	b.box(Vector3(1.22, 2.2, 0), Vector3(0.08, 0.75, 1.4), "frame", Role.WOOD)
	for z: float in [-0.35, 0.35]:
		b.box(Vector3(1.26, 2.2, z), Vector3(0.06, 0.6, 0.55), "lit", Role.LIT, EXACT)
	b.box(Vector3(-0.75, 0.72, 0.89), Vector3(0.8, 1.35, 0.07), "cabin2", Role.WOOD)
	b.pillar(Vector3(-0.75, 1, 0.9), 0.0, 0.0, 0.01, "glass", Role.GLASS)
	for x: float in [0.25, 0.85]:
		b.push(x, 0.8, 0.88, 0, PI / 2.0)
		b.pillar(Vector3.ZERO, 0.21, 0.21, 0.08, "funnel", Role.METAL, {"sides": 10})
		b.pillar(Vector3(0, 0.06, 0), 0.14, 0.14, 0.05, "lit", Role.LIT, {"sides": 10})
		b.pop()
	b.pillar(Vector3(-0.95, 1.25, -0.15), 0.36, 0.33, 0.8, "hull", Role.TUG, {"sides": 10})
	b.pillar(Vector3(-0.95, 2.05, -0.15), 0.33, 0.32, 0.35, "cabin", Role.TUG, {"sides": 10})
	b.pillar(Vector3(-0.95, 2.4, -0.15), 0.32, 0.34, 0.35, "rubber", Role.TUG, {"sides": 10})
	b.box(Vector3(-0.95, 1.75, 0.17), Vector3(0.36, 0.3, 0.08), "sheet1", Role.SHEET)
	b.pot(Vector3(-0.1, 2.9, 0.45), 0.55, 3)
	b.pot(Vector3(0.35, 2.9, 0.6), 0.42, 4)
	b.lamp(Vector3(1.25, 3.12, 0), 0.17, "lamp", 2.0)
	b.pillar(Vector3(0.55, 3, -0.3), 0.05, 0.03, 1.9, "wood2", Role.WOOD)
	b.box(Vector3(0.55, 4.2, -0.3), Vector3(0.05, 0.05, 1.2), "wood2", Role.WOOD)
	b.cloth(Vector3(0.23, 4.85, -0.3), 0.6, 0.34, "cloth2", {"sway": 2.0})
	b.tube(Vector3(0.55, 4.8, -0.3), Vector3(-1.9, 1.5, -0.2), 0.015, 0.015, "rope", Role.CABLE)
	b.pillar(Vector3(0.85, 3, 0.4), 0.05, 0.12, 0.3, "funnel", Role.METAL, {"sides": 8})
	b.pop()
	b.lamp(Vector3(3.0, 1.75, 0.62), 0.11, "njade", 0.5)
	b.lamp(Vector3(2.8, 1.75, -0.62), 0.11, "nred", 0.5)
	b.neon([Vector3(-1.3, 3.52, 1.09), Vector3(-0.2, 3.56, 1.12), Vector3(0.9, 3.6, 1.09)], 0.035, "namber", 0.02)
	b.neon_text("MAVIS", Vector3(-1.06, 2.03, 0.9), 0.36, "nred", {"comes_on": 0.03, "gap": 0.98, "radius": 0.032, "power": 0.22})

static func _working_deck(b: WardKit) -> void:
	b.box(Vector3(-3.05, 0.92, 0.35), Vector3(0.75, 0.55, 0.7), "wood", Role.WOOD, {"turn_y": 0.2})
	b.box(Vector3(-3.1, 1.32, 0.3), Vector3(0.55, 0.35, 0.5), "sheet3", Role.WOOD, {"turn_y": -0.15})
	b.pillar(Vector3(-2.35, 0.62, -0.4), 0.28, 0.28, 0.65, "tank", Role.TANK, {"sides": 9})
	for side: float in [-1.0, 1.0]:
		b.pillar(Vector3(-3.55, 0.6, side * 0.35), 0.09, 0.09, 0.65, "hull2")
	b.box(Vector3(-3.55, 1.12, 0), Vector3(0.12, 0.12, 1), "hull2", Role.METAL)
	for i in 3:
		b.pillar(Vector3(2.2, 0.98 + i * 0.09, -0.35), 0.34 - i * 0.03, 0.34 - i * 0.03, 0.08, "rope", Role.CABLE, {"sides": 9})
	b.pillar(Vector3(3.2, 1.2, 0), 0.1, 0.12, 0.5, "hull2")
	b.pot(Vector3(1.3, 0.86, -0.7), 0.55, 8)
	for z: float in [0.9, -0.9]:
		for x: float in [-2.6, -3.9]:
			b.pillar(Vector3(x, 0.9, z), 0.035, 0.035, 1.5, "steel")
	for e in 4:
		b.box(Vector3(-3.25, 2.42, -0.78 + e * 0.52), Vector3(1.75, 0.06, 0.5), "cloth1" if e % 2 else "tarp1", Role.CLOTH, {"turn_z": 0.07})
