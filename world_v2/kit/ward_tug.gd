class_name WardTug
extends RefCounted
# The hull, deck and tyres RhodaKit builds RHODA on: bow along +x, 8.4 m long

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
